import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;

import java.io.IOException;
import java.io.OutputStream;
import java.net.InetSocketAddress;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class VetClinicApp {

    private static Map<String, String> loadConfig() {
        Map<String, String> cfg = new HashMap<>();
        Path envPath = Path.of(".env");
        if (!Files.exists(envPath)) {
            envPath = Path.of("app", ".env");
        }
        if (Files.exists(envPath)) {
            try {
                for (String rawLine : Files.readAllLines(envPath, StandardCharsets.UTF_8)) {
                    String line = rawLine.trim();
                    if (line.isEmpty() || line.startsWith("#")) {
                        continue;
                    }
                    int eq = line.indexOf('=');
                    if (eq > 0) {
                        cfg.put(line.substring(0, eq).trim(), line.substring(eq + 1).trim());
                    }
                }
            } catch (IOException ignored) {
            }
        }
        for (String key : List.of("DB_HOST", "DB_PORT", "DB_NAME", "DB_USER", "DB_PASSWORD", "APP_PORT")) {
            String envVal = System.getenv(key);
            if (envVal != null && !envVal.isBlank()) {
                cfg.put(key, envVal.trim());
            }
        }
        return cfg;
    }

    private static Connection openConnection(Map<String, String> cfg) throws SQLException {
        String host = cfg.getOrDefault("DB_HOST", "127.0.0.1");
        String port = cfg.getOrDefault("DB_PORT", "3307");
        String dbName = cfg.getOrDefault("DB_NAME", "vetclinic_final");
        String user = cfg.get("DB_USER");
        String password = cfg.get("DB_PASSWORD");

        if (user == null || user.isBlank() || password == null || password.isBlank()) {
            throw new SQLException("Database credentials are not configured in environment or app/.env.");
        }

        String jdbcUrl = "jdbc:mysql://" + host + ":" + port + "/" + dbName
                + "?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=Asia/Manila";
        return DriverManager.getConnection(jdbcUrl, user, password);
    }

    private static String safeDbError(SQLException ex) {
        return "Database operation failed (SQLState=" + ex.getSQLState()
                + ", ErrorCode=" + ex.getErrorCode()
                + "). Check server reachability, database name, and local .env credentials.";
    }

    // ---------- JSON / Form Utilities ----------

    private static String escapeJson(String s) {
        if (s == null) return "";
        return s.replace("\\", "\\\\")
                .replace("\"", "\\\"")
                .replace("\n", "\\n")
                .replace("\r", "")
                .replace("\t", "\\t");
    }

    private static String toJsonObject(Map<String, Object> row) {
        StringBuilder sb = new StringBuilder("{");
        int i = 0;
        for (Map.Entry<String, Object> e : row.entrySet()) {
            if (i++ > 0) sb.append(",");
            sb.append("\"").append(escapeJson(e.getKey())).append("\":");
            Object v = e.getValue();
            if (v == null) {
                sb.append("null");
            } else if (v instanceof Number || v instanceof Boolean) {
                sb.append(v);
            } else {
                sb.append("\"").append(escapeJson(String.valueOf(v))).append("\"");
            }
        }
        sb.append("}");
        return sb.toString();
    }

    private static String toJsonArray(List<Map<String, Object>> rows) {
        StringBuilder sb = new StringBuilder("[");
        for (int i = 0; i < rows.size(); i++) {
            if (i > 0) sb.append(",");
            sb.append(toJsonObject(rows.get(i)));
        }
        sb.append("]");
        return sb.toString();
    }

    private static Map<String, String> parseBody(HttpExchange exchange) throws IOException {
        String raw = new String(exchange.getRequestBody().readAllBytes(), StandardCharsets.UTF_8).trim();
        Map<String, String> map = new HashMap<>();
        if (raw.isEmpty()) return map;
        if (raw.startsWith("{") && raw.endsWith("}")) {
            String inner = raw.substring(1, raw.length() - 1).trim();
            if (inner.isEmpty()) return map;
            List<String> parts = new ArrayList<>();
            boolean inQuotes = false;
            StringBuilder cur = new StringBuilder();
            for (int i = 0; i < inner.length(); i++) {
                char c = inner.charAt(i);
                if (c == '"' && (i == 0 || inner.charAt(i - 1) != '\\')) {
                    inQuotes = !inQuotes;
                    cur.append(c);
                } else if (c == ',' && !inQuotes) {
                    parts.add(cur.toString());
                    cur.setLength(0);
                } else {
                    cur.append(c);
                }
            }
            parts.add(cur.toString());
            for (String p : parts) {
                int colon = p.indexOf(':');
                if (colon > 0) {
                    String k = unquote(p.substring(0, colon).trim());
                    String v = unquote(p.substring(colon + 1).trim());
                    if (!"null".equals(p.substring(colon + 1).trim())) {
                        map.put(k, v);
                    }
                }
            }
        } else {
            for (String pair : raw.split("&")) {
                int eq = pair.indexOf('=');
                if (eq > 0) {
                    String k = URLDecoder.decode(pair.substring(0, eq), StandardCharsets.UTF_8);
                    String v = URLDecoder.decode(pair.substring(eq + 1), StandardCharsets.UTF_8);
                    map.put(k, v);
                }
            }
        }
        return map;
    }

    private static String unquote(String s) {
        if (s.length() >= 2 && s.startsWith("\"") && s.endsWith("\"")) {
            return s.substring(1, s.length() - 1).replace("\\\"", "\"").replace("\\\\", "\\");
        }
        return s;
    }

    private static void sendJson(HttpExchange exchange, int status, String json) throws IOException {
        byte[] body = json.getBytes(StandardCharsets.UTF_8);
        exchange.getResponseHeaders().set("Content-Type", "application/json; charset=utf-8");
        exchange.sendResponseHeaders(status, body.length);
        try (OutputStream os = exchange.getResponseBody()) {
            os.write(body);
        }
    }

    private static void sendError(HttpExchange exchange, int status, String message) throws IOException {
        Map<String, Object> err = new LinkedHashMap<>();
        err.put("status", status);
        err.put("error", message);
        sendJson(exchange, status, toJsonObject(err));
    }

    private static String parseQueryParam(String query, String targetKey) {
        if (query == null || query.isBlank()) return null;
        for (String pair : query.split("&")) {
            int idx = pair.indexOf('=');
            if (idx > 0 && pair.substring(0, idx).equals(targetKey)) {
                return URLDecoder.decode(pair.substring(idx + 1), StandardCharsets.UTF_8);
            }
        }
        return null;
    }

    private static Integer parsePathId(String path, String prefix) {
        if (!path.startsWith(prefix)) return null;
        String tail = path.substring(prefix.length());
        if (tail.isEmpty() || tail.contains("/")) return null;
        try {
            int parsed = Integer.parseInt(tail);
            return parsed > 0 ? parsed : null;
        } catch (NumberFormatException ex) {
            return null;
        }
    }

    private static boolean hasInvalidPathId(String path, String prefix) {
        return path.startsWith(prefix) && !path.substring(prefix.length()).isEmpty() && parsePathId(path, prefix) == null;
    }

    private static boolean isBlank(String s) {
        return s == null || s.trim().isEmpty();
    }

    private static boolean isValidEmail(String s) {
        if (isBlank(s)) return false;
        String t = s.trim();
        return t.length() <= 120 && t.matches("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$");
    }

    // ---------- Read Views (F1) ----------

    private static List<Map<String, Object>> queryAppointments(Map<String, String> cfg, String statusFilter)
            throws SQLException {
        boolean hasFilter = !isBlank(statusFilter) && !statusFilter.equalsIgnoreCase("ALL");
        String sql = "SELECT appointment_id, appointment_date, status, pet_name, species, "
                + "owner_name, owner_phone, vet_name, specialization, reason_for_visit, consultation_fee "
                + "FROM v_appointment_schedule "
                + (hasFilter ? "WHERE status = ? " : "")
                + "ORDER BY appointment_id";

        List<Map<String, Object>> rows = new ArrayList<>();
        try (Connection conn = openConnection(cfg);
             PreparedStatement stmt = conn.prepareStatement(sql)) {
            if (hasFilter) {
                stmt.setString(1, statusFilter.toUpperCase());
            }
            try (ResultSet rs = stmt.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("appointment_id", rs.getInt("appointment_id"));
                    row.put("appointment_date", rs.getString("appointment_date"));
                    row.put("status", rs.getString("status"));
                    row.put("pet_name", rs.getString("pet_name"));
                    row.put("species", rs.getString("species"));
                    row.put("owner_name", rs.getString("owner_name"));
                    row.put("owner_phone", rs.getString("owner_phone"));
                    row.put("vet_name", rs.getString("vet_name"));
                    row.put("specialization", rs.getString("specialization"));
                    row.put("reason_for_visit", rs.getString("reason_for_visit"));
                    row.put("consultation_fee", rs.getBigDecimal("consultation_fee").toPlainString());
                    rows.add(row);
                }
            }
        }
        return rows;
    }

    private static List<Map<String, Object>> queryVaccines(Map<String, String> cfg) throws SQLException {
        String sql = "SELECT vaccine_id, vaccine_name, unit_fee, doses_available, doses_administered "
                + "FROM v_vaccine_inventory_usage ORDER BY vaccine_id";
        List<Map<String, Object>> rows = new ArrayList<>();
        try (Connection conn = openConnection(cfg);
             PreparedStatement stmt = conn.prepareStatement(sql);
             ResultSet rs = stmt.executeQuery()) {
            while (rs.next()) {
                Map<String, Object> row = new LinkedHashMap<>();
                row.put("vaccine_id", rs.getInt("vaccine_id"));
                row.put("vaccine_name", rs.getString("vaccine_name"));
                row.put("unit_fee", rs.getBigDecimal("unit_fee").toPlainString());
                row.put("doses_available", rs.getInt("doses_available"));
                row.put("doses_administered", rs.getInt("doses_administered"));
                rows.add(row);
            }
        }
        return rows;
    }

    private static List<Map<String, Object>> queryVets(Map<String, String> cfg) throws SQLException {
        String sql = "SELECT vet_id, first_name, last_name, license_no, specialization FROM veterinarian ORDER BY vet_id";
        List<Map<String, Object>> rows = new ArrayList<>();
        try (Connection conn = openConnection(cfg);
             PreparedStatement stmt = conn.prepareStatement(sql);
             ResultSet rs = stmt.executeQuery()) {
            while (rs.next()) {
                Map<String, Object> row = new LinkedHashMap<>();
                row.put("vet_id", rs.getInt("vet_id"));
                row.put("first_name", rs.getString("first_name"));
                row.put("last_name", rs.getString("last_name"));
                row.put("license_no", rs.getString("license_no"));
                row.put("specialization", rs.getString("specialization"));
                rows.add(row);
            }
        }
        return rows;
    }

    // ---------- Resource 1: Owners CRUD (F2) ----------

    private static List<Map<String, Object>> listOwners(Map<String, String> cfg) throws SQLException {
        String sql = "SELECT owner_id, first_name, last_name, phone_number, email FROM owner ORDER BY owner_id";
        List<Map<String, Object>> rows = new ArrayList<>();
        try (Connection conn = openConnection(cfg);
             PreparedStatement stmt = conn.prepareStatement(sql);
             ResultSet rs = stmt.executeQuery()) {
            while (rs.next()) {
                rows.add(mapOwner(rs));
            }
        }
        return rows;
    }

    private static Map<String, Object> getOwnerById(Map<String, String> cfg, int id) throws SQLException {
        String sql = "SELECT owner_id, first_name, last_name, phone_number, email FROM owner WHERE owner_id = ?";
        try (Connection conn = openConnection(cfg);
             PreparedStatement stmt = conn.prepareStatement(sql)) {
            stmt.setInt(1, id);
            try (ResultSet rs = stmt.executeQuery()) {
                return rs.next() ? mapOwner(rs) : null;
            }
        }
    }

    private static Map<String, Object> mapOwner(ResultSet rs) throws SQLException {
        Map<String, Object> row = new LinkedHashMap<>();
        row.put("owner_id", rs.getInt("owner_id"));
        row.put("first_name", rs.getString("first_name"));
        row.put("last_name", rs.getString("last_name"));
        row.put("phone_number", rs.getString("phone_number"));
        row.put("email", rs.getString("email"));
        return row;
    }

    private static void handleOwners(HttpExchange exchange, Map<String, String> cfg) throws IOException {
        String method = exchange.getRequestMethod();
        String path = exchange.getRequestURI().getPath();
        if (hasInvalidPathId(path, "/api/owners/")) {
            sendError(exchange, 400, "Invalid owner ID: must be a positive integer.");
            return;
        }
        Integer id = parsePathId(path, "/api/owners/");

        try {
            if ("GET".equals(method) && "/api/owners".equals(path)) {
                sendJson(exchange, 200, toJsonArray(listOwners(cfg)));
                return;
            }
            if ("GET".equals(method) && id != null) {
                Map<String, Object> owner = getOwnerById(cfg, id);
                if (owner == null) {
                    sendError(exchange, 404, "Owner #" + id + " not found.");
                    return;
                }
                sendJson(exchange, 200, toJsonObject(owner));
                return;
            }
            if ("POST".equals(method) && "/api/owners".equals(path)) {
                Map<String, String> body = parseBody(exchange);
                String fn = body.get("first_name");
                String ln = body.get("last_name");
                String phone = body.get("phone_number");
                String email = body.get("email");
                if (isBlank(fn) || isBlank(ln) || isBlank(phone) || isBlank(email)) {
                    sendError(exchange, 400, "first_name, last_name, phone_number, and email are required.");
                    return;
                }
                if (!isValidEmail(email)) {
                    sendError(exchange, 400, "Invalid email format: expected name@domain.tld.");
                    return;
                }
                String sql = "INSERT INTO owner (first_name, last_name, phone_number, email) VALUES (?, ?, ?, ?)";
                try (Connection conn = openConnection(cfg);
                     PreparedStatement stmt = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
                    stmt.setString(1, fn.trim());
                    stmt.setString(2, ln.trim());
                    stmt.setString(3, phone.trim());
                    stmt.setString(4, email.trim());
                    int affected = stmt.executeUpdate();
                    if (affected != 1) {
                        sendError(exchange, 500, "Owner insert affected 0 rows.");
                        return;
                    }
                    try (ResultSet keys = stmt.getGeneratedKeys()) {
                        int newId = keys.next() ? keys.getInt(1) : -1;
                        sendJson(exchange, 201, toJsonObject(getOwnerById(cfg, newId)));
                    }
                }
                return;
            }
            if ("PUT".equals(method) && id != null) {
                if (getOwnerById(cfg, id) == null) {
                    sendError(exchange, 404, "Owner #" + id + " not found.");
                    return;
                }
                Map<String, String> body = parseBody(exchange);
                String fn = body.get("first_name");
                String ln = body.get("last_name");
                String phone = body.get("phone_number");
                String email = body.get("email");
                if (isBlank(fn) || isBlank(ln) || isBlank(phone) || isBlank(email)) {
                    sendError(exchange, 400, "first_name, last_name, phone_number, and email are required.");
                    return;
                }
                if (!isValidEmail(email)) {
                    sendError(exchange, 400, "Invalid email format: expected name@domain.tld.");
                    return;
                }
                String sql = "UPDATE owner SET first_name = ?, last_name = ?, phone_number = ?, email = ? WHERE owner_id = ?";
                try (Connection conn = openConnection(cfg);
                     PreparedStatement stmt = conn.prepareStatement(sql)) {
                    stmt.setString(1, fn.trim());
                    stmt.setString(2, ln.trim());
                    stmt.setString(3, phone.trim());
                    stmt.setString(4, email.trim());
                    stmt.setInt(5, id);
                    int affected = stmt.executeUpdate();
                    if (affected != 1) {
                        sendError(exchange, 404, "Owner #" + id + " was not updated.");
                        return;
                    }
                }
                sendJson(exchange, 200, toJsonObject(getOwnerById(cfg, id)));
                return;
            }
            if ("DELETE".equals(method) && id != null) {
                if (getOwnerById(cfg, id) == null) {
                    sendError(exchange, 404, "Owner #" + id + " not found.");
                    return;
                }
                String sql = "DELETE FROM owner WHERE owner_id = ?";
                try (Connection conn = openConnection(cfg);
                     PreparedStatement stmt = conn.prepareStatement(sql)) {
                    stmt.setInt(1, id);
                    int affected = stmt.executeUpdate();
                    if (affected != 1) {
                        sendError(exchange, 404, "Owner #" + id + " could not be deleted.");
                        return;
                    }
                }
                Map<String, Object> res = new LinkedHashMap<>();
                res.put("deleted", true);
                res.put("owner_id", id);
                sendJson(exchange, 200, toJsonObject(res));
                return;
            }
            sendError(exchange, 405, "Method or path not supported.");
        } catch (SQLException ex) {
            if (ex.getErrorCode() == 1062) {
                sendError(exchange, 409, "Duplicate unique value: phone_number or email already exists.");
            } else if (ex.getErrorCode() == 1451) {
                sendError(exchange, 409, "Cannot delete owner #" + id + ": owner is still referenced by existing pets.");
            } else if (ex.getErrorCode() == 1406) {
                sendError(exchange, 400, "Input value exceeds maximum column length for owner.");
            } else {
                sendError(exchange, 500, safeDbError(ex));
            }
        }
    }

    // ---------- Resource 2: Pets CRUD (F2) ----------

    private static List<Map<String, Object>> listPets(Map<String, String> cfg) throws SQLException {
        String sql = "SELECT p.pet_id, p.owner_id, CONCAT(o.first_name, ' ', o.last_name) AS owner_name, "
                + "p.pet_name, p.species, p.age "
                + "FROM pet AS p INNER JOIN owner AS o ON o.owner_id = p.owner_id "
                + "ORDER BY p.pet_id";
        List<Map<String, Object>> rows = new ArrayList<>();
        try (Connection conn = openConnection(cfg);
             PreparedStatement stmt = conn.prepareStatement(sql);
             ResultSet rs = stmt.executeQuery()) {
            while (rs.next()) {
                rows.add(mapPet(rs));
            }
        }
        return rows;
    }

    private static Map<String, Object> getPetById(Map<String, String> cfg, int id) throws SQLException {
        String sql = "SELECT p.pet_id, p.owner_id, CONCAT(o.first_name, ' ', o.last_name) AS owner_name, "
                + "p.pet_name, p.species, p.age "
                + "FROM pet AS p INNER JOIN owner AS o ON o.owner_id = p.owner_id "
                + "WHERE p.pet_id = ?";
        try (Connection conn = openConnection(cfg);
             PreparedStatement stmt = conn.prepareStatement(sql)) {
            stmt.setInt(1, id);
            try (ResultSet rs = stmt.executeQuery()) {
                return rs.next() ? mapPet(rs) : null;
            }
        }
    }

    private static Map<String, Object> mapPet(ResultSet rs) throws SQLException {
        Map<String, Object> row = new LinkedHashMap<>();
        row.put("pet_id", rs.getInt("pet_id"));
        row.put("owner_id", rs.getInt("owner_id"));
        row.put("owner_name", rs.getString("owner_name"));
        row.put("pet_name", rs.getString("pet_name"));
        row.put("species", rs.getString("species"));
        row.put("age", rs.getInt("age"));
        return row;
    }

    private static void handlePets(HttpExchange exchange, Map<String, String> cfg) throws IOException {
        String method = exchange.getRequestMethod();
        String path = exchange.getRequestURI().getPath();
        if (hasInvalidPathId(path, "/api/pets/")) {
            sendError(exchange, 400, "Invalid pet ID: must be a positive integer.");
            return;
        }
        Integer id = parsePathId(path, "/api/pets/");

        try {
            if ("GET".equals(method) && "/api/pets".equals(path)) {
                sendJson(exchange, 200, toJsonArray(listPets(cfg)));
                return;
            }
            if ("GET".equals(method) && id != null) {
                Map<String, Object> pet = getPetById(cfg, id);
                if (pet == null) {
                    sendError(exchange, 404, "Pet #" + id + " not found.");
                    return;
                }
                sendJson(exchange, 200, toJsonObject(pet));
                return;
            }
            if ("POST".equals(method) && "/api/pets".equals(path)) {
                Map<String, String> body = parseBody(exchange);
                String ownerIdStr = body.get("owner_id");
                String petName = body.get("pet_name");
                String species = body.get("species");
                String ageStr = body.get("age");
                if (isBlank(ownerIdStr) || isBlank(petName) || isBlank(species) || isBlank(ageStr)) {
                    sendError(exchange, 400, "owner_id, pet_name, species, and age are required.");
                    return;
                }
                int ownerId, age;
                try {
                    ownerId = Integer.parseInt(ownerIdStr.trim());
                    age = Integer.parseInt(ageStr.trim());
                } catch (NumberFormatException ex) {
                    sendError(exchange, 400, "owner_id and age must be valid integers.");
                    return;
                }
                if (age < 0 || age > 40) {
                    sendError(exchange, 400, "Pet age must be between 0 and 40.");
                    return;
                }
                String sql = "INSERT INTO pet (owner_id, pet_name, species, age) VALUES (?, ?, ?, ?)";
                try (Connection conn = openConnection(cfg);
                     PreparedStatement stmt = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
                    stmt.setInt(1, ownerId);
                    stmt.setString(2, petName.trim());
                    stmt.setString(3, species.trim());
                    stmt.setInt(4, age);
                    int affected = stmt.executeUpdate();
                    if (affected != 1) {
                        sendError(exchange, 500, "Pet insert affected 0 rows.");
                        return;
                    }
                    try (ResultSet keys = stmt.getGeneratedKeys()) {
                        int newId = keys.next() ? keys.getInt(1) : -1;
                        sendJson(exchange, 201, toJsonObject(getPetById(cfg, newId)));
                    }
                }
                return;
            }
            if ("PUT".equals(method) && id != null) {
                if (getPetById(cfg, id) == null) {
                    sendError(exchange, 404, "Pet #" + id + " not found.");
                    return;
                }
                Map<String, String> body = parseBody(exchange);
                String ownerIdStr = body.get("owner_id");
                String petName = body.get("pet_name");
                String species = body.get("species");
                String ageStr = body.get("age");
                if (isBlank(ownerIdStr) || isBlank(petName) || isBlank(species) || isBlank(ageStr)) {
                    sendError(exchange, 400, "owner_id, pet_name, species, and age are required.");
                    return;
                }
                int ownerId, age;
                try {
                    ownerId = Integer.parseInt(ownerIdStr.trim());
                    age = Integer.parseInt(ageStr.trim());
                } catch (NumberFormatException ex) {
                    sendError(exchange, 400, "owner_id and age must be valid integers.");
                    return;
                }
                if (age < 0 || age > 40) {
                    sendError(exchange, 400, "Pet age must be between 0 and 40.");
                    return;
                }
                String sql = "UPDATE pet SET owner_id = ?, pet_name = ?, species = ?, age = ? WHERE pet_id = ?";
                try (Connection conn = openConnection(cfg);
                     PreparedStatement stmt = conn.prepareStatement(sql)) {
                    stmt.setInt(1, ownerId);
                    stmt.setString(2, petName.trim());
                    stmt.setString(3, species.trim());
                    stmt.setInt(4, age);
                    stmt.setInt(5, id);
                    int affected = stmt.executeUpdate();
                    if (affected != 1) {
                        sendError(exchange, 404, "Pet #" + id + " was not updated.");
                        return;
                    }
                }
                sendJson(exchange, 200, toJsonObject(getPetById(cfg, id)));
                return;
            }
            if ("DELETE".equals(method) && id != null) {
                if (getPetById(cfg, id) == null) {
                    sendError(exchange, 404, "Pet #" + id + " not found.");
                    return;
                }
                String sql = "DELETE FROM pet WHERE pet_id = ?";
                try (Connection conn = openConnection(cfg);
                     PreparedStatement stmt = conn.prepareStatement(sql)) {
                    stmt.setInt(1, id);
                    int affected = stmt.executeUpdate();
                    if (affected != 1) {
                        sendError(exchange, 404, "Pet #" + id + " could not be deleted.");
                        return;
                    }
                }
                Map<String, Object> res = new LinkedHashMap<>();
                res.put("deleted", true);
                res.put("pet_id", id);
                sendJson(exchange, 200, toJsonObject(res));
                return;
            }
            sendError(exchange, 405, "Method or path not supported.");
        } catch (SQLException ex) {
            if (ex.getErrorCode() == 1452) {
                sendError(exchange, 400, "Invalid owner_id: referenced owner does not exist.");
            } else if (ex.getErrorCode() == 1451) {
                sendError(exchange, 409, "Cannot delete pet #" + id + ": pet has existing appointments or vaccination records.");
            } else if (ex.getErrorCode() == 3819) {
                sendError(exchange, 400, "Database CHECK constraint violated for pet.");
            } else if (ex.getErrorCode() == 1406) {
                sendError(exchange, 400, "Input value exceeds maximum column length for pet.");
            } else {
                sendError(exchange, 500, safeDbError(ex));
            }
        }
    }

    // ---------- Atomic Multi-Record Business Transaction (F2) ----------
    // Invariant: vaccine.doses_available never becomes negative, and every
    // decrement has exactly one matching vaccination_record row.

    private static void handleAdministerVaccination(HttpExchange exchange, Map<String, String> cfg)
            throws IOException {
        if (!"POST".equals(exchange.getRequestMethod())) {
            sendError(exchange, 405, "Use POST /api/vaccinations/administer.");
            return;
        }
        Map<String, String> body = parseBody(exchange);
        String petIdStr = body.get("pet_id");
        String vaccineIdStr = body.get("vaccine_id");
        String vetIdStr = body.get("vet_id");
        String dateStr = body.get("vaccination_date");
        String notes = body.get("notes");

        if (isBlank(petIdStr) || isBlank(vaccineIdStr) || isBlank(vetIdStr) || isBlank(dateStr)) {
            sendError(exchange, 400, "pet_id, vaccine_id, vet_id, and vaccination_date are required.");
            return;
        }
        int petId, vaccineId, vetId;
        try {
            petId = Integer.parseInt(petIdStr.trim());
            vaccineId = Integer.parseInt(vaccineIdStr.trim());
            vetId = Integer.parseInt(vetIdStr.trim());
        } catch (NumberFormatException ex) {
            sendError(exchange, 400, "pet_id, vaccine_id, and vet_id must be valid integers.");
            return;
        }
        LocalDate parsedDate;
        try {
            parsedDate = LocalDate.parse(dateStr.trim());
        } catch (DateTimeParseException ex) {
            sendError(exchange, 400, "Invalid vaccination_date: expected valid YYYY-MM-DD date.");
            return;
        }
        String normalizedDate = parsedDate.toString();

        try (Connection conn = openConnection(cfg)) {
            conn.setAutoCommit(false);
            try {
                // Step 1: Lock vaccine row FOR UPDATE to prevent concurrent last-dose race
                int stockBefore;
                String vaccineName;
                String lockSql = "SELECT vaccine_name, doses_available FROM vaccine WHERE vaccine_id = ? FOR UPDATE";
                try (PreparedStatement lockStmt = conn.prepareStatement(lockSql)) {
                    lockStmt.setInt(1, vaccineId);
                    try (ResultSet rs = lockStmt.executeQuery()) {
                        if (!rs.next()) {
                            conn.rollback();
                            sendError(exchange, 404, "Vaccine #" + vaccineId + " not found. Transaction rolled back.");
                            return;
                        }
                        vaccineName = rs.getString("vaccine_name");
                        stockBefore = rs.getInt("doses_available");
                    }
                }

                // Step 2: Conditional atomic stock decrement + affected-row verification
                String decSql = "UPDATE vaccine SET doses_available = doses_available - 1 "
                        + "WHERE vaccine_id = ? AND doses_available > 0";
                try (PreparedStatement decStmt = conn.prepareStatement(decSql)) {
                    decStmt.setInt(1, vaccineId);
                    int changed = decStmt.executeUpdate();
                    if (changed != 1) {
                        conn.rollback();
                        sendError(exchange, 409, "No available doses for " + vaccineName + ". Transaction rolled back.");
                        return;
                    }
                }

                // Step 3: Insert matching vaccination_record on the SAME connection
                String insSql = "INSERT INTO vaccination_record (pet_id, vaccine_id, vet_id, vaccination_date, notes) "
                        + "VALUES (?, ?, ?, ?, ?)";
                try (PreparedStatement insStmt = conn.prepareStatement(insSql)) {
                    insStmt.setInt(1, petId);
                    insStmt.setInt(2, vaccineId);
                    insStmt.setInt(3, vetId);
                    insStmt.setString(4, normalizedDate);
                    if (isBlank(notes)) {
                        insStmt.setNull(5, java.sql.Types.VARCHAR);
                    } else {
                        insStmt.setString(5, notes.trim());
                    }
                    int inserted = insStmt.executeUpdate();
                    if (inserted != 1) {
                        conn.rollback();
                        sendError(exchange, 500, "Vaccination record insert failed. Transaction rolled back.");
                        return;
                    }
                }

                // Step 4: Both mutations succeeded -> commit atomically
                conn.commit();

                Map<String, Object> res = new LinkedHashMap<>();
                res.put("committed", true);
                res.put("pet_id", petId);
                res.put("vaccine_id", vaccineId);
                res.put("vaccine_name", vaccineName);
                res.put("vet_id", vetId);
                res.put("vaccination_date", normalizedDate);
                res.put("doses_before", stockBefore);
                res.put("doses_after", stockBefore - 1);
                sendJson(exchange, 201, toJsonObject(res));
            } catch (SQLException ex) {
                try {
                    conn.rollback();
                } catch (SQLException ignored) {
                }
                if (ex.getErrorCode() == 1062) {
                    sendError(exchange, 409, "Duplicate vaccination record for same pet, vaccine, and date. Rolled back stock decrement.");
                } else if (ex.getErrorCode() == 1452) {
                    sendError(exchange, 400, "Invalid pet_id or vet_id foreign key. Rolled back stock decrement.");
                } else if (ex.getErrorCode() == 1292) {
                    sendError(exchange, 400, "Invalid vaccination_date value rejected by MySQL. Rolled back stock decrement.");
                } else {
                    sendError(exchange, 500, safeDbError(ex) + " Transaction rolled back.");
                }
            } finally {
                try {
                    conn.setAutoCommit(true);
                } catch (SQLException ignored) {
                }
            }
        } catch (SQLException ex) {
            sendError(exchange, 500, safeDbError(ex));
        }
    }

    // ---------- CLI Mode ----------

    private static void runCli(Map<String, String> cfg, String statusFilter) {
        try {
            List<Map<String, Object>> appts = queryAppointments(cfg, statusFilter);
            System.out.println("=== VetClinic App (JDBC Read): v_appointment_schedule ===");
            System.out.printf("%-4s | %-19s | %-9s | %-9s | %-16s | %-18s | %8s%n",
                    "ID", "Date", "Status", "Pet", "Owner", "Veterinarian", "Fee");
            System.out.println("-".repeat(98));
            for (Map<String, Object> r : appts) {
                System.out.printf("%-4s | %-19s | %-9s | %-9s | %-16s | %-18s | %8s%n",
                        r.get("appointment_id"), r.get("appointment_date"), r.get("status"),
                        r.get("pet_name"), r.get("owner_name"), r.get("vet_name"), r.get("consultation_fee"));
            }
            System.out.println("Total appointments read: " + appts.size());

            List<Map<String, Object>> vacs = queryVaccines(cfg);
            System.out.println("\n=== VetClinic App (JDBC Read): v_vaccine_inventory_usage ===");
            System.out.printf("%-4s | %-22s | %8s | %9s | %12s%n",
                    "ID", "Vaccine", "Unit Fee", "Available", "Administered");
            System.out.println("-".repeat(66));
            for (Map<String, Object> r : vacs) {
                System.out.printf("%-4s | %-22s | %8s | %9s | %12s%n",
                        r.get("vaccine_id"), r.get("vaccine_name"), r.get("unit_fee"),
                        r.get("doses_available"), r.get("doses_administered"));
            }
            System.out.println("Total vaccines read: " + vacs.size());
        } catch (SQLException ex) {
            System.err.println(safeDbError(ex));
            System.exit(1);
        }
    }

    public static void main(String[] args) throws Exception {
        Map<String, String> cfg = loadConfig();

        boolean cliMode = false;
        String statusFilter = null;
        for (String arg : args) {
            if (arg.equals("--cli")) {
                cliMode = true;
            } else if (arg.startsWith("--status=")) {
                statusFilter = arg.substring("--status=".length());
            }
        }

        if (cliMode) {
            runCli(cfg, statusFilter);
            return;
        }

        int port = Integer.parseInt(cfg.getOrDefault("APP_PORT", "8085"));
        HttpServer server = HttpServer.create(new InetSocketAddress("127.0.0.1", port), 0);

        server.createContext("/", exchange -> {
            Path htmlPath = Path.of("public", "index.html");
            if (!Files.exists(htmlPath)) {
                htmlPath = Path.of("app", "public", "index.html");
            }
            byte[] bytes = Files.readAllBytes(htmlPath);
            exchange.getResponseHeaders().set("Content-Type", "text/html; charset=utf-8");
            exchange.sendResponseHeaders(200, bytes.length);
            try (OutputStream os = exchange.getResponseBody()) {
                os.write(bytes);
            }
        });

        server.createContext("/api/appointments", exchange -> {
            try {
                String filter = parseQueryParam(exchange.getRequestURI().getQuery(), "status");
                sendJson(exchange, 200, toJsonArray(queryAppointments(cfg, filter)));
            } catch (SQLException ex) {
                sendError(exchange, 500, safeDbError(ex));
            }
        });

        server.createContext("/api/vaccines", exchange -> {
            try {
                sendJson(exchange, 200, toJsonArray(queryVaccines(cfg)));
            } catch (SQLException ex) {
                sendError(exchange, 500, safeDbError(ex));
            }
        });

        server.createContext("/api/vets", exchange -> {
            try {
                sendJson(exchange, 200, toJsonArray(queryVets(cfg)));
            } catch (SQLException ex) {
                sendError(exchange, 500, safeDbError(ex));
            }
        });

        server.createContext("/api/owners", exchange -> handleOwners(exchange, cfg));
        server.createContext("/api/pets", exchange -> handlePets(exchange, cfg));
        server.createContext("/api/vaccinations/administer", exchange -> handleAdministerVaccination(exchange, cfg));

        server.start();
        System.out.println("VetClinic server running at http://127.0.0.1:" + port);
    }
}
