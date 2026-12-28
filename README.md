# Cargo — Карго ачаа бүртгэл, хяналтын апп

Flutter ашиглан хөгжүүлсэн, гадаадаас ирж буй ачааг бүртгэж, төлөвийн өөрчлөлт болон төлбөрийг хянах мобайл апп. Хэрэглэгч өөрийн ачааг бүртгэж хянах, админ бүх ачааг удирдах зориулалттай.

## Оюутны мэдээлэл, тариф

| Мэдээлэл | Утга |
| --- | --- |
| Оюутны код | 23B1NUM0898 |
| Кодын сүүлийн цифр | 8 |
| 1 кг-ийн тариф | 3,300 ₮ |
| Хамгийн бага төлбөр | 3,000 ₮ |

Тарифын томьёо: `2500 + 100 × 8 = 3300 ₮/кг`.

Үнэ = жин × тарифын үржвэрийг бүхэл төгрөгт дугуйлсан дүн ба 3,000 ₮-ийн аль их нь.

```dart
final pricing = Pricing(8);
```

Тооцоолол нь `lib/core/pricing.dart` файлд, тарифаар бодсон үнийг шалгах дүрэм нь `firestore.rules` файлд байна.

| Жин | Төлбөр |
| ---: | ---: |
| 0.5 кг | 3,000 ₮ |
| 1 кг | 3,300 ₮ |
| 2.5 кг | 8,250 ₮ |
| 3 кг | 9,900 ₮ |

## Ажиллуулах заавар

### 1. Шаардлагатай хэрэгслүүд

- Flutter SDK (туршсан хувилбар: 3.47.9), Dart 3.13.7
- Android SDK, Android Studio эсвэл VS Code
- Firebase Authentication болон Cloud Firestore
- Node.js болон Firebase CLI (Security Rules нийтлэх шаардлагатай бол)

### 2. Төслийг татаж, сангууд суулгах

```bash
git clone https://github.com/Temuujin-Demberel/cargo-mobile.git
cd cargo-mobile
flutter pub get
flutter doctor
```

### 3. Firebase тохируулах

Төсөл нь Firebase-ийн `cargo-temuujin-0898` төслийн тохиргоог ашиглана. `lib/firebase_options.dart` файлыг `main.dart`-аас уншиж Firebase-г эхлүүлнэ.

Хэрэв өөрийн Firebase төсөлд холбох шаардлагатай бол:

1. Firebase Console дээр төсөл үүсгэнэ.
2. Authentication → Sign-in method → Email/Password үйлчилгээг идэвхжүүлнэ.
3. Cloud Firestore өгөгдлийн сан үүсгэнэ.
4. FlutterFire CLI-аар Android болон Web платформын тохиргоог үүсгэнэ.

```bash
dart pub global activate flutterfire_cli
flutterfire configure --platforms=android,web
```

Аппын нэвтрэх дэлгэц утас, нууц үг ашиглана. Repository нь утасны дугаарыг дотоод `@cargo.example` имэйл хэлбэрт хөрвүүлж Firebase Authentication-д дамжуулна. Нууц үг SQLite болон Firestore-д ил текстээр хадгалагдахгүй.

Өөрийн Firebase төсөлд тохируулсан тохиолдолд `firestore.rules` файлыг тухайн төсөлдөө нийтэлнэ. Одоогийн туршилтын төсөлд rules нийтлэх команд:

```bash
npx firebase-tools login
npx firebase-tools deploy --only firestore:rules --project cargo-temuujin-0898
```

### 4. Android төхөөрөмж дээр ажиллуулах

USB debugging идэвхжүүлсэн Android утас эсвэл Android Emulator холбоно.

```bash
flutter devices
flutter run
```

Олон төхөөрөмж холбогдсон үед `flutter devices` командын харуулсан ID-г ашиглан төхөөрөмжөө сонгоно: `flutter run -d <device-id>`.

### 5. Web дээр ажиллуулах

SQLite-ийн Web хувилбарт `web/sqlite3.wasm`, `web/sqflite_sw.js` файлууд хэрэгтэй. Хэрэв уг файлууд байхгүй бол:

```bash
dart run sqflite_common_ffi_web:setup
```

Windows дээр Microsoft Edge ашиглан ажиллуулах:

```bash
flutter run -d edge --web-hostname=127.0.0.1 --web-port=5173
```

### 6. Release APK үүсгэх

```bash
flutter build apk --release
```

APK гарах зам: `build/app/outputs/flutter-apk/app-release.apk`.

## Админы туршилтын бүртгэл

| Талбар | Утга |
| --- | --- |
| Утас | 99110533 |
| Нууц үг | 12345678 |
| Роль | `admin` |

Энэ нь зөвхөн шалгалтын зориулалттай туршилтын бүртгэл. Админ аппын бүртгэлийн формоор үүсдэггүй. Firebase Authentication дэх бүртгэл болон `users/{uid}` баримтын `role: admin` утгыг Firebase Console-оос урьдчилан тохируулсан байна. Шалгалтын дараа туршилтын нууц үгийг солино; бодит хэрэглээний нууц үгийг README болон Git-д нийтлэхгүй.

## Үндсэн боломжууд

| Үйлдэл | Хэрэглэгч | Админ |
| --- | :---: | :---: |
| Өөрийн бүртгэл үүсгэх | ✓ | — |
| Ачаа харах | Өөрийн | Бүгд |
| Ачаа нэмэх | ✓ | — |
| Тайлбар засах, устгах | Зөвхөн бүртгүүлсэн төлөвт | — |
| Жин, үнэ бүртгэх | — | ✓ |
| Төлөв урагшлуулах | — | ✓ |
| Трак код, утсаар хайх, төлвөөр шүүх | — | ✓ |
| Төлөвийн түүх харах | Өөрийн | Бүгд |
| Олгогдоогүй ачааны нийт төлбөр | ✓ | — |

Ачааны трак кодыг хүргэлтийн байгууллагаас авсан дугаараар бүртгэнэ. Код нь 8–20 латин үсэг, тооноос бүрдэх бөгөөд том үсгээр хадгалж, давхардахыг хориглоно.

### Ачааны төлөв

```text
Бүртгүүлсэн
    ↓
Агуулахад ирсэн
    ↓
Тээвэрлэж байна
    ↓
УБ-д ирсэн
    ↓
Олгосон
```

- Төлөвийг зөвхөн нэг алхмаар урагшлуулна.
- Жинг зөвхөн агуулахад ирсэн төлөвт, 0-ээс их, 1000 кг хүртэл оруулна.
- Жингүй ачааг тээвэрлэж байна төлөвт шилжүүлэх боломжгүй.
- Төлөв солих үед түүхийг огноотой бүртгэнэ.

## Архитектур ба өгөгдөл хадгалалт

```text
Дэлгэц (UI)
    ↓
Provider (төлөв удирдлага)
    ↓
Repository (бизнес логик, өгөгдлийн зохицуулалт)
    ├─ Firebase Auth / Cloud Firestore
    └─ SQLite DAO (локал өгөгдөл)
```

- **Provider:** хэрэглэгчийн нэвтрэлтийн төлөв, ачааны жагсаалт, ачаалж буй, алдаа, хоосон болон өгөгдөлтэй төлөвүүд.
- **go_router:** маршрутын удирдлага, рольд тохирсон нүүр хуудас, админ болон хэрэглэгчийн замын хамгаалалт.
- **Firebase Authentication:** нэвтрэлт, бүртгэл, хадгалагдсан session.
- **Cloud Firestore:** хэрэглэгч, ачаа, төлөвийн түүхийн үндсэн өгөгдөл; Security Rules-ээр роль, эзэмшил, төлөвийн шилжилтийг шалгана.
- **SQLite (sqflite):** `user`, `cargo`, `cargo_history` хүснэгтүүд, гадаад түлхүүр болон transaction. Хэрэглэгч өмнө нь синк хийгдсэн өөрийн мэдээллийг офлайн харах боломжтой. Шинээр нэвтрэх болон өөрчлөлт хийхэд интернет шаардлагатай.

Firestore-д `users/{uid}`, `cargo/{trckCode}`, `cargo/{trckCode}/history/{status}` бүтэц ашиглана. Төлөв болон түүхийн өөрчлөлтийг transaction-аар хамтад нь бичнэ. Хэрэглэгчийн жагсаалтыг сервер дээр эзэмшигчээр шүүж, Dart дээр үүссэн огноогоор эрэмбэлнэ.

### Хавтасны бүтэц

```text
cargo-mobile/
├── android/                  # Android платформын тохиргоо
├── web/                      # Web платформ, SQLite worker
├── docs/
│   └── screenshots/          # Дэлгэцийн зургууд
├── lib/
│   ├── main.dart             # Firebase, SQLite, dependency initialization
│   ├── app.dart              # MaterialApp, Provider, router
│   ├── router.dart           # go_router, role redirect
│   ├── firebase_options.dart
│   ├── core/
│   │   ├── pricing.dart      # Үнэ, тариф
│   │   ├── permissions.dart  # Роль ба үйлдлийн эрх
│   │   ├── validators.dart
│   │   ├── cargo_form_validators.dart
│   │   └── cargo_theme.dart
│   ├── models/
│   │   ├── user.dart
│   │   ├── cargo.dart
│   │   ├── cargo_status.dart
│   │   └── cargo_history.dart
│   ├── data/
│   │   ├── auth_repository.dart
│   │   ├── cargo_repository.dart
│   │   ├── firebase/
│   │   │   └── cargo_cloud_repository.dart
│   │   └── local/
│   │       ├── app_database.dart
│   │       ├── user_dao.dart
│   │       ├── cargo_dao.dart
│   │       └── cargo_history_dao.dart
│   ├── providers/
│   │   ├── auth_provider.dart
│   │   └── cargo_provider.dart
│   └── screens/
│       ├── auth/
│       │   ├── login_screen.dart
│       │   ├── register_screen.dart
│       │   └── splash_screen.dart
│       ├── home_screen.dart
│       ├── admin_home_screen.dart
│       ├── cargo_detail_screen.dart
│       ├── cargo_form_screen.dart
│       ├── cargo_list.dart
│       ├── weight_dialog.dart
│       └── ...                # Нийтлэг UI компонентууд
├── test/
│   └── widget_test.dart      # Unit, repository, widget тест
├── firestore.rules           # Firebase эрхийн хамгаалалт
├── firebase.json
├── pubspec.yaml
└── README.md
```

## Дэлгэцийн зургууд

Аппыг Android эмулятор дээр ажиллуулах үед авсан бодит дэлгэцийн зургууд.

| 1. Нэвтрэх | 2. Хэрэглэгчийн нүүр | 3. Ачаа нэмэх |
| --- | --- | --- |
| <img src="docs/screenshots/01-login.webp" width="230" alt="Нэвтрэх дэлгэц"> | <img src="docs/screenshots/02-customer.webp" width="230" alt="Миний ачаа, нийт төлбөр"> | <img src="docs/screenshots/03-add-cargo.webp" width="230" alt="Ачаа бүртгэх форм"> |

| 4. Ачааны дэлгэрэнгүй | 5. Админы нүүр | 6. Админы ачааны дэлгэрэнгүй |
| --- | --- | --- |
| <img src="docs/screenshots/04-cargo-detail.webp" width="230" alt="Ачааны мэдээлэл, үнэ, төлөвийн түүх"> | <img src="docs/screenshots/05-admin.webp" width="230" alt="Админы ачааны жагсаалт, хайлт, шүүлт"> | <img src="docs/screenshots/06-admin-detail.webp" width="230" alt="Жин бүртгэх, төлөв шилжүүлэх дүрэм"> |

### Нэмэлт: Офлайн горим

Интернэт холболтгүй үед хэрэглэгч SQLite-д хадгалсан ачааны мэдээллийг харах боломжтой. Офлайн үед мэдээлэл өөрчлөх үйлдэл идэвхгүй байна.

<img src="docs/screenshots/07-offline.webp" width="230" alt="Хэрэглэгчийн офлайн горим">

## Тест

```bash
flutter analyze
flutter test
```

Нэг тестийн файлд үнэ, төлөвийн дүрэм, validator, эрхийн шалгалт, SQLite синк, Firebase mock, router болон widget-ийн тестүүдийг багтаасан.

Өмнөх нэгтгэсэн засварыг туршсан үр дүн:

- `flutter analyze` — алдаа, анхааруулгагүй.
- `flutter test` — 21 тест амжилттай (18 unit/repository, 3 widget).
- Firestore emulator — эрх, эзэмшил, давхардал, төлөв/түүхийн 5 бүлэг шалгалт амжилттай.
- Web release build — амжилттай (Cupertino icon font-ийн блоклохгүй анхааруулгатай).

Эдгээр нь тусгаарласан тестийн орчны үр дүн; бодит Firebase төсөл болон Android төхөөрөмж дээрх эцсийн үйл ажиллагааг тусад нь баталгаажуулна.

## Хийж амжаагүй болон үлдсэн ажил

- Android Emulator дээр ажиглагдсан гацалт (ANR) болон ачааны мэдээлэл татах алдааны шалтгааныг бодит төхөөрөмж дээр оношлох.
- Бодит Firebase төсөл дээр хэрэглэгч бүртгүүлэхээс админ ачаа олгох хүртэлх бүтэн урсгал, release APK-г эцэслэн шалгах.
- Баркод/QR уншуулж трак код бүртгэх, төлөв өөрчлөгдөх үед push мэдэгдэл илгээх зэрэг нэмэлт боломжийг хэрэгжүүлээгүй.
- Офлайн үед шинээр бүртгүүлэх, нэвтрэх, ачаа өөрчлөх боломжгүй; өмнө хадгалсан мэдээллийг харах горим ашигладаг.

## Ашигласан материал, AI хэрэгсэл

- Flutter, Dart болон Firebase-ийн албан ёсны баримт бичиг.
- ShopLite лабораторийн жишээнээс Repository, Provider, Stream болон Firebase Architecture-ийн арга барил.
- ChatGPT/AI: архитектур төлөвлөлт, кодын хэсгүүдийг боловсруулах, алдаа оношлох, regression тест бичих, README болон дэлгэцийн тестийн зураг бэлтгэхэд ашигласан.

Аппын үндсэн зорилго нь шаардлагын дагуу ачааны төлөв, үнэ, эзэмшлийн мэдээллийг удирдах бөгөөд UI, төлөв болон өгөгдлийн давхаргыг тусгаарласан байна.
