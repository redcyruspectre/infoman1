# INFOMAN1 Week 18 — Final Examination Submission Manifest

**Student:** Red Cyrus Oloresisimo  
**Student ID:** 2510818  
**Section:** BSIT-II  
**Enrollment Track:** INFOMAN1-only (individual submission; sole author of all schema, SQL, Java/JDBC application, testing, and documentation artifacts)  
**Project Title:** Veterinary Clinic Management System (`vetclinic_final`)

---

## 1. Repository and Final Release Locations

| Item | Exact Path / URL |
|---|---|
| Personal GitHub Repository | https://github.com/redcyruspectre/infoman1 (`main` branch) |
| Week 18 Final Exam Folder | https://github.com/redcyruspectre/infoman1/tree/main/week18 |
| Frozen Final Application Path | https://github.com/redcyruspectre/infoman1/tree/main/app (`app/src/VetClinicApp.java`, `app/public/index.html`, `app/.env.example`) |
| Final Database Release Bundle | https://github.com/redcyruspectre/infoman1/tree/main/week18/release |
| Prior Milestone Folders (Intact) | `week13/` (F1) · `week14/` (F2) · `week15/` (F3) · `week16/` (F4) · `week17/` (F5) |
| Database Server & Runtime | MySQL Community Server **9.7.2** (`InnoDB`, `127.0.0.1:3307`) · JDK **25.0.1 LTS** · MySQL Connector/J **9.2.0** |

---

## 2. Unlisted YouTube Walkthrough & Chapter Timestamps

- **Unlisted YouTube Video URL:** `<UNLISTED_YOUTUBE_URL_PENDING>` *(replace with the unlisted YouTube link after recording and verifying signed-out playback)*
- **Visibility:** Unlisted (not private, not public)
- **Playback Verification:** Confirm playback, legibility, and clear narration in a signed-out / incognito browser window before submitting to Moodle.

### Walkthrough Chapter Index (All 8 Required Segments)

| Chapter | Planned Timestamp | Segment | Artifacts & Live Test Data Shown |
|---|---|---|---|
| **Ch. 1** | `0:00` | Identity, Problem & Frozen Release | Student info, `infoman1/week18/`, `app/`, `week18/release/`, MySQL `9.7.2` |
| **Ch. 2** | `1:30` | ERD, 3NF Normalization & Constraints | `week13/erd.png`, `week18/release/schema.sql`, `owner` → `pet` → `appointment`/`vaccination_record`, `ON DELETE RESTRICT`, `UNIQUE`, `CHECK` |
| **Ch. 3** | `3:00` | Running Application CRUD & Delete Policy | Create `Ramon Vega` + `Toby` (`age=2`), reload/inspect MySQL, update `age -> 3`, reject `bad-email` & `/api/owners/abc` (`400`), reject dup email (`409`), block `DELETE /api/owners/1` (`409` RESTRICT), clean delete temp rows (`200`) |
| **Ch. 4** | `5:30` | Joined Views, Base-Row Reflection & `EXPLAIN` | `week18/release/views.sql`, `v_appointment_schedule` (5 rows), `v_vaccine_inventory_usage` (`Bordetella=0` vs `COUNT(*)`), live view update after `UPDATE`/transaction, Week 16 `EXPLAIN` plan |
| **Ch. 5** | `7:30` | Atomic Transaction, Failure Rollback & Savepoint | `handleAdministerVaccination` (`VetClinicApp.java:655`): commit `Bordetella 8 -> 7` + record `4 -> 5`; post-write failure `pet_id=999` (`400`) leaves `Anti-Rabies=25`; SQL `SAVEPOINT` partial (`13/4`) vs. full (`14/4`) rollback |
| **Ch. 6** | `9:30` | Least-Privilege Accounts & Revoke/Restore | `SHOW GRANTS` for `vetclinic_app@127.0.0.1` & `vetclinic_report@127.0.0.1`; `ERROR 1142` on `CREATE TABLE`, `DELETE vaccination_record`, report `INSERT pet` & `SELECT owner`; `REVOKE` → denied → restore → allowed |
| **Ch. 7** | `11:30` | Verification, Defect Diagnosis & Recovery | `week18/test_matrix.md`, Defects 1 & 2 (`2026-13-45` `500 -> 400`, `/api/owners/abc` `405 -> 400`, `not-an-email` `201 -> 400`), `mysqldump --single-transaction` restore into separate target (`03_final_privileges_and_restore.txt`) |
| **Ch. 8** | `13:30` | Individual Ownership & Known Limitations | Individual technical summary and honest scope limitations |

---

## 3. Contributors and Authorship

- **Red Cyrus Oloresisimo (2510818, BSIT-II):** 100% individual authorship across all milestones (Weeks 13–18): relational modeling & 3NF ERD, MySQL DDL/seed/views/access-control SQL, cumulative Java 25 HTTP/JDBC application (`app/`), transaction/savepoint scripts, cross-layer defect fixes, test matrices, backup/restore rehearsals, and final narrated walkthrough.

---

## 4. Honest Known Limitations

1. **Manual logical backup only:** Backups use `mysqldump --single-transaction` manually on one local host; automated scheduling, binary-log point-in-time recovery (PITR), and off-host replication are out of scope.
2. **No end-user login/RBAC interface:** Because this is an INFOMAN1-only submission, security focuses on MySQL least-privilege identity separation (`vetclinic_app`, `vetclinic_report`, scoped backup/restore accounts) rather than browser user authentication.
3. **Hard `ON DELETE RESTRICT` policy:** Deleting owners with pets or pets with appointments/immunizations is intentionally blocked (`409` / `ERROR 1451`) to protect clinical audit history; soft deletion is not implemented.
4. **Sequential concurrency verification & small-dataset `EXPLAIN`:** Last-dose race protection (`SELECT ... FOR UPDATE` + conditional `UPDATE`) and secondary index candidates (`idx_appointment_status_date`) were verified sequentially on the 5-row seed rather than under multi-threaded load benchmarks.
5. **Local loopback rehearsal:** Application (`127.0.0.1:8085`) and MySQL (`127.0.0.1:3307`) run locally; public internet hosting is neither required nor configured.
