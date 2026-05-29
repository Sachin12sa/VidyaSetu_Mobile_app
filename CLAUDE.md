# Shikshara — Flutter App Architecture Reference
## Master Intelligence File for Claude Sessions

Read this entirely before writing any code in this project.

---

## 1. Project Identity

- **App Name:** Shikshara
- **Tagline:** "Run Your School, The Smart Way"
- **Package ID:** `com.shikshara.app`
- **Backend:** Laravel multi-tenant SaaS at `*.yoursaas.test` (dev) / `*.yoursaas.com` (prod)
- **Backend Repo:** `/Users/sachinadhikari/Desktop/laravel/SAAS-school-management-system`
- **Flutter Repo:** `/Users/sachinadhikari/Desktop/laravel/Shikshara_app`

---

## 2. Tech Stack

| Layer | Technology |
|---|---|
| Framework | Flutter (Dart) |
| State Management | **None** — uses VSScope (InheritedWidget) for shared state |
| HTTP Client | Dio (wrapped in ApiClient — never use Dio directly in screens) |
| Auth | Laravel Sanctum Bearer tokens |
| Local Storage | flutter_secure_storage via VSStorage |
| Biometrics | local_auth |
| QR Scanning | mobile_scanner |
| Fonts | Google Fonts — Outfit only |

---

## 3. Architecture — The Golden Rules

### Rule 1: All API calls go through ApiClient
File: `lib/core/api/api_client.dart`
- NEVER import Dio in a screen or widget
- NEVER call `_dio.get/post` outside ApiClient
- Add every new endpoint as a method on ApiClient

### Rule 2: VSScope is the single source of truth
File: `lib/core/providers/vs_scope.dart`
- Access via `VSScope.of(context)` — gives you: `.client`, `.user`, `.subdomain`, `.features`, `.capabilities`
- Push new screens via `VSScope.push(context, Screen())` — this re-wraps the screen in VSScope so it still works
- NEVER pass ApiClient or UserModel down via constructor if VSScope is available

### Rule 3: Data extraction pattern — MANDATORY
The Laravel backend has two response formats:
- `paginated()` → `{ success: true, data: [...list...], pagination: {...} }` — data IS the flat List
- `success(map)` → `{ success: true, data: { key: [...], other: ... } }` — data is a Map

**Always check type before casting:**
```dart
// For paginated responses (notices, students, homework, etc.):
final list = (res['data'] is List ? res['data'] : []) as List;

// For success(map) responses (attendance, fees, dashboard, etc.):
final raw = res['data'];
final data = (raw is Map ? raw : {}) as Map<String, dynamic>;
final list = (data['key'] ?? data['alt_key'] ?? []) as List;
```

**Never do:** `final list = res['data'] as List;` — will crash if data is a Map.

### Rule 4: Feature gating
```dart
final scope = VSScope.of(context);
// Plan-level gate (tenant has this module):
if (scope.hasFeature('library')) { /* show */ }
if (scope.hasFeature('transport')) { /* show */ }
// User-level gate (user has this permission):
if (scope.can('can_manage_library')) { /* show */ }
if (scope.can('can_approve_leave')) { /* show */ }
```

### Rule 5: Never hardcode fallback data
```dart
// WRONG:
final tasks = data['tasks'] ?? [{'title': 'Clean classrooms', 'time': '7:00 AM'}];

// RIGHT:
final tasks = (data['tasks'] ?? []) as List;
// Then: if (tasks.isEmpty) show VSEmptyState(...)
```

### Rule 6: Refresh pattern — every writable screen needs this
```dart
int _refreshKey = 0;
// On VSFutureScreen: key: ValueKey(_refreshKey),
// After any write operation: setState(() => _refreshKey++);
```

---

## 4. Design System

### Colors — always use VSColors
File: `lib/core/theme/vs_colors.dart`

| Token | Usage |
|---|---|
| `VSColors.bg` | Page background (`#07111C`) |
| `VSColors.surface` | Tab bar, app bar (`#0C1B2E`) |
| `VSColors.card` | Card backgrounds (`#0F2340`) |
| `VSColors.teal` | Brand accent, primary actions (`#00C8A8`) |
| `VSColors.green` | Success, present, paid (`#34D399`) |
| `VSColors.red` | Error, absent, danger (`#F87171`) |
| `VSColors.orange` | Warning, pending (`#FB923C`) |
| `VSColors.blue` | Info, teacher accent (`#60A5FA`) |
| `VSColors.amber` | Librarian accent (`#F59E0B`) |
| `VSColors.purple` | Super admin accent (`#A855F7`) |
| `VSColors.text` | Primary text (`#DCF0EC`) |
| `VSColors.sub` | Secondary text (`#7AAEC0`) |
| `VSColors.muted` | Disabled / placeholder (`#3D6680`) |
| `VSColors.border` | Dividers / borders |

**Never use raw `Color(0xFF...)` for semantic colors — always use VSColors tokens.**

### Role accent colors (use `user.accentColor`)
- Admin → `VSColors.teal`
- Principal / Vice Principal → `VSColors.red`
- Teacher → `VSColors.blue`
- Librarian → `VSColors.amber`
- Accountant → `VSColors.green`
- Receptionist → `VSColors.violet`
- Student → `VSColors.teal`
- Parent → `VSColors.teal`

### Shared Widgets — always reuse
| Widget | File | Usage |
|---|---|---|
| `VSCard` | `lib/shared/widgets/vs_card.dart` | All card containers |
| `VSFutureScreen<T>` | `lib/shared/widgets/vs_future.dart` | Any async data screen |
| `VSEmptyState` | `lib/shared/widgets/vs_future.dart` | Empty data states |
| `VSSectionLabel` | `lib/shared/widgets/vs_section_label.dart` | Section headers |
| `VSPill` | `lib/shared/widgets/vs_pill.dart` | Status badges |
| `VSStatBox` | `lib/shared/widgets/vs_stat_box.dart` | Stat cards in 3-column rows |
| `AppHeader` | `lib/shared/widgets/app_header.dart` | Top app bar (school name, notifications) |
| `VSBottomTabBar` | `lib/shared/widgets/bottom_tab_bar.dart` | Bottom navigation |

**Font:** Always `GoogleFonts.outfit()` — never any other font.

---

## 5. Role System

### user_type values (from backend)
| user_type | Role | tabRole key |
|---|---|---|
| 1 | School Admin | `admin` |
| 2 | Teacher (default) | `teacher` |
| 2 | Principal / VP | `principal` |
| 2 | Librarian | `librarian` |
| 2 | Accountant | `accountant` |
| 2 | Receptionist | `receptionist` |
| 2 | General Staff | `general_staff` |
| 3 | Student | `student` |
| 4 | Parent | `parent` |

### tabRole routing
- `UserModel.tabRole` → drives which tab set is shown (see `bottom_tab_bar.dart::tabsForRole()`)
- `UserModel.designation` is the raw staff_role from backend (e.g. "principal", "librarian")
- When user_type=2: designation field drives the tabRole

### Adding a new screen to tabs
1. Add `VSTabItem(id: 'screen_id', label: '...', icon: Icons.X)` to correct role in `bottom_tab_bar.dart`
2. Add `case 'screen_id': return ScreenWidget(role: user.tabRole);` in `home_shell.dart::_buildScreen()`
3. Only show the tab if feature is enabled: wrap in `if (scope.hasFeature('feature_name'))`

---

## 6. Screen File Map

```
lib/features/
├── auth/               login, school selector, change password
├── attendance/         attendance_screen.dart (student/teacher/admin views)
├── calendar/           calendar_screen.dart
├── dashboard/          one file per role (student, teacher, admin, principal, etc.)
├── exam_results/       exam_results_screen.dart
├── exams/              exam_list_screen.dart
├── fees/               fees_screen.dart (student/parent/admin/accountant views)
├── home/               home_shell.dart (main scaffold + routing)
├── homework/           homework_screen.dart (student/teacher/admin views)
├── leave/              leave_screen.dart (apply + approve)
├── library/            library_screen.dart (books + search)
├── notices/            notices_screen.dart + notice_detail_screen.dart
├── notifications/      notifications_screen.dart
├── payslip/            payslip_screen.dart
├── profile/            profile_screen.dart
├── qr_scanner/         qr_scanner_screen.dart
├── settings/           settings_screen.dart
├── students/           students_screen.dart + student_detail_screen.dart
├── timetable/          timetable_screen.dart
└── transport/          transport_screen.dart (TO BUILD — Phase 7)
```

---

## 7. API Response Patterns

### Base URL
- Dev: `https://{subdomain}.yoursaas.test/api/v1/`
- Prod: `https://{subdomain}.yoursaas.com/api/v1/`

### Auth
All protected routes: `Authorization: Bearer {token}` header (auto-added by ApiClient interceptor)

### Response envelope
```json
// success(data) — data is a Map
{ "success": true, "message": "OK", "data": { "key": "value" } }

// success(Resource) — data is a Map (single object)
{ "success": true, "data": { "id": 1, "name": "..." } }

// paginated() — data is a FLAT LIST (NOT nested)
{ "success": true, "data": [...items...], "pagination": { "current_page": 1, ... } }

// error
{ "success": false, "message": "Error message" }
```

### Key endpoints
| Endpoint | Method | Who |
|---|---|---|
| `/auth/login` | POST | Public |
| `/auth/logout` | POST | All |
| `/auth/update-fcm` | POST | All (FCM token) |
| `/me` | GET | All |
| `/features` | GET | All (feature + capability flags) |
| `/dashboard` | GET | All (role-aware response) |
| `/attendance` | GET | All (role-aware) |
| `/attendance/mark` | POST | Teacher + Admin |
| `/fees` | GET | Student/Parent/Admin/Accountant |
| `/homework` | GET | All (role-filtered) |
| `/homework/{id}/submit` | POST | Student only |
| `/homework/{id}/submissions` | GET | Teacher only |
| `/homework/{id}/submissions/{subId}/grade` | PUT | Teacher only |
| `/notices` | GET | All |
| `/notices` | POST | Teacher + Admin |
| `/students` | GET | Teacher + Admin |
| `/leave` | GET/POST | Staff |
| `/leave/pending` | GET | Admin + Principal |
| `/leave/{id}/status` | PUT | Admin + Principal |
| `/payslip` | GET | Staff |
| `/library` | GET | All |
| `/library/issue` | POST | Librarian |
| `/library/return/{id}` | POST | Librarian |
| `/qr/{code}` | GET | Teacher + Admin |
| `/qr/mark` | POST | Teacher + Admin |
| `/transport/my-bus` | GET | Student + Parent (TO BUILD) |
| `/transport/routes` | GET | Admin (TO BUILD) |
| `/visitors` | POST | Receptionist (TO BUILD) |
| `/visitors/{id}/checkout` | PUT | Receptionist (TO BUILD) |

---

## 8. Common Patterns & Snippets

### VSFutureScreen (standard screen wrapper)
```dart
VSFutureScreen<Map<String, dynamic>>(
  key: ValueKey(_refreshKey),        // needed for refresh
  future: () => client.someApi(),
  skeletonRows: 4,
  builder: (res) {
    final data = (res['data'] ?? res) as Map<String, dynamic>;
    // ... build UI
  },
)
```

### Bottom sheet for forms
```dart
showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  backgroundColor: VSColors.surface,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
  ),
  builder: (sheetCtx) => StatefulBuilder(
    builder: (sheetCtx, setSheet) => Padding(
      padding: EdgeInsets.only(
        left: 20, right: 20, top: 20,
        bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // form fields...
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: VSColors.teal, elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
          ),
          // ...
        ),
      ]),
    ),
  ),
);
```

### SnackBar feedback
```dart
// Success:
ScaffoldMessenger.of(context).showSnackBar(
  const SnackBar(content: Text('Done!'), backgroundColor: VSColors.green),
);
// Error:
ScaffoldMessenger.of(context).showSnackBar(
  SnackBar(content: Text('Failed: $e')),
);
```

---

## 9. Build Phases Reference

| Phase | What | Status |
|---|---|---|
| 0 | CLAUDE.md created | ✅ Done |
| 1 | Remove all hardcoded fallback data from dashboards | 🔲 |
| 2 | Student & Parent: homework submit, fee receipts, exam schedule, multi-child | 🔲 |
| 3 | Teacher: assign homework, grade submissions, timetable nav | 🔲 |
| 4 | Admin & Principal: student filter, leave refresh, homework overview | 🔲 |
| 5 | Other staff: librarian search, accountant collect, receptionist visitor | 🔲 |
| 6 | Full homework submission system (backend + flutter) | 🔲 |
| 7 | Transport / Bus info (backend + flutter) | 🔲 |

---

## 10. Backend Reference

**Backend CLAUDE.md:** `/Users/sachinadhikari/Desktop/laravel/SAAS-school-management-system/CLAUDE.md`

Key backend rules relevant to the app:
- Tenancy: every API call must go to `{subdomain}.yoursaas.test` — the domain auto-scopes the tenant
- Auth: Laravel Sanctum, `auth:sanctum` middleware on all protected routes
- `ApiResponse` trait: `success()`, `paginated()`, `error()` — see patterns above
- User types: 1=Admin, 2=Staff, 3=Student, 4=Parent
- `TeacherScopeService`: auto-detects teacher's assigned classes — backend handles class filtering for teachers
- All teacher-submitted data is auto-scoped to their tenant and classes
