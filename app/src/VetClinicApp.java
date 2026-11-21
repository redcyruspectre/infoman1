import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;

import java.io.IOException;
import java.io.OutputStream;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.HashMap;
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

    private static List<Map<String, Object>> queryAppointments(Map<String, String> cfg, String statusFilter)
            throws SQLException {
        boolean hasFilter = statusFilter != null && !statusFilter.isBlank()
                && !statusFilter.equalsIgnoreCase("ALL");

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
                    Map<String, Object> row = new HashMap<>();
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
                Map<String, Object> row = new HashMap<>();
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

    private static String escapeJson(String s) {
        if (s == null) return "";
        return s.replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n").replace("\r", "");
    }

    private static String toJsonArray(List<Map<String, Object>> rows, List<String> keys) {
        StringBuilder sb = new StringBuilder("[");
        for (int i = 0; i < rows.size(); i++) {
            if (i > 0) sb.append(",");
            sb.append("{");
            Map<String, Object> row = rows.get(i);
            for (int j = 0; j < keys.size(); j++) {
                if (j > 0) sb.append(",");
                String k = keys.get(j);
                Object v = row.get(k);
                sb.append("\"").append(k).append("\":");
                if (v instanceof Number) {
                    sb.append(v);
                } else {
                    sb.append("\"").append(escapeJson(String.valueOf(v))).append("\"");
                }
            }
            sb.append("}");
        }
        sb.append("]");
        return sb.toString();
    }

    private static void sendResponse(HttpExchange exchange, int status, String contentType, byte[] body)
            throws IOException {
        exchange.getResponseHeaders().set("Content-Type", contentType);
        exchange.sendResponseHeaders(status, body.length);
        try (OutputStream os = exchange.getResponseBody()) {
            os.write(body);
        }
    }

    private static String parseQueryParam(String query, String targetKey) {
        if (query == null || query.isBlank()) return null;
        for (String pair : query.split("&")) {
            int idx = pair.indexOf('=');
            if (idx > 0 && pair.substring(0, idx).equals(targetKey)) {
                return pair.substring(idx + 1);
            }
        }
        return null;
    }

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

        List<String> apptKeys = List.of("appointment_id", "appointment_date", "status", "pet_name",
                "species", "owner_name", "owner_phone", "vet_name", "specialization",
                "reason_for_visit", "consultation_fee");
        List<String> vacKeys = List.of("vaccine_id", "vaccine_name", "unit_fee",
                "doses_available", "doses_administered");

        server.createContext("/", exchange -> {
            Path htmlPath = Path.of("public", "index.html");
            if (!Files.exists(htmlPath)) {
                htmlPath = Path.of("app", "public", "index.html");
            }
            byte[] bytes = Files.readAllBytes(htmlPath);
            sendResponse(exchange, 200, "text/html; charset=utf-8", bytes);
        });

        server.createContext("/api/appointments", exchange -> {
            try {
                String filter = parseQueryParam(exchange.getRequestURI().getQuery(), "status");
                List<Map<String, Object>> rows = queryAppointments(cfg, filter);
                sendResponse(exchange, 200, "application/json; charset=utf-8",
                        toJsonArray(rows, apptKeys).getBytes(StandardCharsets.UTF_8));
            } catch (SQLException ex) {
                String errJson = "{\"error\":\"" + escapeJson(safeDbError(ex)) + "\"}";
                sendResponse(exchange, 500, "application/json; charset=utf-8",
                        errJson.getBytes(StandardCharsets.UTF_8));
            }
        });

        server.createContext("/api/vaccines", exchange -> {
            try {
                List<Map<String, Object>> rows = queryVaccines(cfg);
                sendResponse(exchange, 200, "application/json; charset=utf-8",
                        toJsonArray(rows, vacKeys).getBytes(StandardCharsets.UTF_8));
            } catch (SQLException ex) {
                String errJson = "{\"error\":\"" + escapeJson(safeDbError(ex)) + "\"}";
                sendResponse(exchange, 500, "application/json; charset=utf-8",
                        errJson.getBytes(StandardCharsets.UTF_8));
            }
        });

        server.start();
        System.out.println("VetClinic F1 server running at http://127.0.0.1:" + port);
    }
}
