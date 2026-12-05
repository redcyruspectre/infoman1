# INFOMAN1 Week 18 — Release-Readiness Audit (Ongoing Assessment 6)

> **Administrative Audit Notice:** This document fulfills **Separate Ongoing Assessment 6 (Release-Readiness Audit)** from the Final Project Handbook. It verifies submission completeness, repository accessibility, ownership/limitations transparency, and video playback readiness; it is **not** a duplicate of the Week 18 Final Exam answers (`lecture.md`, `test_matrix.md`).

**Student:** Red Cyrus Oloresisimo (2510818) — BSIT-II  
**Track:** INFOMAN1-only (individual project)  
**Repository:** https://github.com/redcyruspectre/infoman1 (`main` branch)

---

## 1. File Manifest and Source Locations

| Artifact / Folder | Exact Repository Path | Present & Verified? |
|---|---|---|
| Submission Manifest & Video Index | `week18/submission.md` | Yes (update YouTube URL before Moodle submit) |
| Final Technical Defense Notes | `week18/lecture.md` | Yes |
| Final Setup & Recovery Runbook | `week18/setup.md` | Yes |
| Final Executed Test Matrix (`F1`–`F15`) | `week18/test_matrix.md` | Yes |
| Release-Readiness Audit (this file) | `week18/readiness.md` | Yes |
| Frozen SQL Release Bundle | `week18/release/` (`schema.sql`, `seed.sql`, `views.sql`, `access_control.sql`, `backup_sample.sql`, `.env.example`, `README.md`) | Yes |
| Final Live Verification Evidence | `week18/evidence/` (`01_final_clean_install_and_views.txt`, `02_final_app_crud_and_tx.txt`, `03_final_privileges_and_restore.txt`, `README.md`) | Yes |
| Frozen Cumulative Application | `app/` (`app/src/VetClinicApp.java`, `app/public/index.html`, `app/.env.example`, `app/README.md`) | Yes |
| Preserved Milestone Folders | `week13/` (F1), `week14/` (F2), `week15/` (F3), `week16/` (F4), `week17/` (F5) | Yes (all intact) |

---

## 2. Final Requirement-to-Document & Video-Timestamp Index

| Core Final Requirement | Implementing Source / SQL | Verification Evidence | Explanation & Video Chapter |
|---|---|---|---|
| 3+ related domain tables, 3NF ERD, PK/FK/UNIQUE/CHECK | `week18/release/schema.sql`, `week13/erd.png` | `week18/evidence/01_final_clean_install_and_views.txt`, `week16/evidence/02_constraints_and_privileges.txt` | `week18/lecture.md` §1 · **Ch. 2 (`1:30`)** |
| Persisted CRUD on 2 principal resources (`owner`, `pet`) + validation & delete policy | `app/src/VetClinicApp.java` (`handleOwners:338`, `handlePets:507`), `app/public/index.html` | `week18/evidence/02_final_app_crud_and_tx.txt`, `week18/test_matrix.md` (`F5`–`F8`) | `week18/lecture.md` §1, §5 · **Ch. 3 (`3:00`)** |
| Join-based SQL views + live reflection + `EXPLAIN` | `week18/release/views.sql`, `week16/verification.sql` | `week18/evidence/01_final_clean_install_and_views.txt`, `week16/evidence/01_verification_sql_run.txt` | `week18/lecture.md` §2 · **Ch. 4 (`5:30`)** |
| Atomic 2-record workflow, post-write rollback & SQL `SAVEPOINT` | `app/src/VetClinicApp.java` (`handleAdministerVaccination:655`), `week14/transactions.sql` | `week18/evidence/01_final_clean_install_and_views.txt`, `02_final_app_crud_and_tx.txt` (`F4`, `F9`, `F10`) | `week18/lecture.md` §3 · **Ch. 5 (`7:30`)** |
| Least-privilege runtime & report accounts + `REVOKE`/restore | `week18/release/access_control.sql` | `week18/evidence/03_final_privileges_and_restore.txt`, `week15/evidence/01_`–`09_` (`F12`–`F14`) | `week18/lecture.md` §4 · **Ch. 6 (`9:30`)** |
| Defect diagnosis, clean setup & separate-target restore | `week16/defects.md`, `week17/restore_report.md`, `week18/setup.md`, `week18/release/backup_sample.sql` | `week16/evidence/04_defects_before_after.txt`, `week18/evidence/03_final_privileges_and_restore.txt` (`F15`) | `week18/lecture.md` §4–5 · **Ch. 7 (`11:30`)** |

---

## 3. Individual Ownership and Known-Limitations Declaration

- **Ownership:** I, **Red Cyrus Oloresisimo (2510818, BSIT-II)**, declare individual authorship of the complete INFOMAN1-only Veterinary Clinic Management System (`app/` and `week13/`–`week18/`). No group members were used, and all test records are fabricated fictional data.
- **Known Limitations Declared:**
  1. Logical `mysqldump` backups are manual on one local host (no automated schedule or binary-log PITR).
  2. No end-user browser login/RBAC UI (INFOMAN1-only track; MySQL enforces database-layer least privilege).
  3. Hard `ON DELETE RESTRICT` policy blocks deleting referenced parents by design (no soft-delete).
  4. Concurrency locking (`SELECT ... FOR UPDATE`) and secondary index analysis (`idx_appointment_status_date`) were verified sequentially on the small seed dataset.
  5. Local loopback deployment only (`127.0.0.1:8085` / `127.0.0.1:3307`).

---

## 4. Repository Access, Secret Hygiene, and Video Playback Checklist

### Repository & Artifact Readiness
- [x] GitHub repository (`https://github.com/redcyruspectre/infoman1`) is accessible and all prior folders (`week13/`–`week17/`) remain intact.
- [x] Secret scan across `week18/` and `app/src/` confirmed `0` real passwords, tokens, or `.env` files committed.
- [x] `.gitignore` excludes `app/.env`, `.env`, `*.local.sql`, `app/build/`, and `app/lib/*.jar`.
- [x] Frozen `week18/release/` SQL bundle matches `app/src/VetClinicApp.java` and installs cleanly from scratch (`01_final_clean_install_and_views.txt`).

### Pre-Submission Video Walkthrough Check *(complete after uploading to YouTube)*
- [ ] Screen walkthrough recorded against the pinned final `week18/` + `app/` release without exposing passwords.
- [ ] Uploaded to YouTube as **Unlisted** (neither Private nor Public).
- [ ] Verified playback in a **signed-out / incognito** browser window (video loads, text/code is readable, narration is audible).
- [ ] Actual unlisted YouTube URL and final verified timestamps inserted into `week18/submission.md` §2 and pasted into both Moodle Final Exam assignments.
