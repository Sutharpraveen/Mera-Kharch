# Play Store Upload – Mera Kharach

Is doc mein bataya gaya hai ki **Mera Kharach** app ko Google Play Store par kaise upload karen.

---

## 1. Release ke liye keystore banana (sirf ek baar)

Play Store par upload karne ke liye app ko **release keystore** se sign karna zaroori hai. Ye keystore aap ek baar banate ho, phir hamesha isi se sign karte ho.

### Keystore create karo

Terminal mein project root (`expensetracker`) se ye command chalao (apna password aur alias replace karo):

```bash
cd android
keytool -genkey -v -keystore upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

- **Password:** strong password yaad rakhna; baad mein `key.properties` mein use hoga.
- **Alias:** agar `upload` na diya ho to jo alias diya, wahi `key.properties` mein `keyAlias` mein likhna.

`upload-keystore.jks` file `android/` folder mein ban jayegi. Is file ko **backup** kar lo (safe jagah) aur **kisi ko share mat karna**.

---

## 2. key.properties set karna

1. `android/key.properties.example` ko copy karke `android/key.properties` banao.
2. `android/key.properties` khol ke apne values bharo:

```properties
storePassword=jo_password_keystore_banate_waqt_diya
keyPassword=wahi_ya_alag_key_password
keyAlias=upload
storeFile=../upload-keystore.jks
```

- `storeFile=../upload-keystore.jks` tab sahi hai jab `upload-keystore.jks` bhi `android/` folder mein ho.
- `key.properties` **git mein commit mat karo** (already `.gitignore` mein hai).

---

## 3. Release App Bundle (AAB) build karna

Project root par:

```bash
flutter clean
flutter pub get
flutter build appbundle
```

Build khatam hone par AAB yahan milega:

`build/app/outputs/bundle/release/app-release.aab`

Yahi file Play Store par upload karni hai (APK nahi).

---

## 4. Play Console par kya karna hai

1. **Google Play Console** (play.google.com/console) par jao, apna developer account se login karo.
2. **Create app** se "Mera Kharach" ke liye nayi app banao (agar pehle se nahi hai).
3. **Release** > **Production** (ya Testing) > **Create new release**.
4. **App bundle** upload karo: `app-release.aab` choose karo.
5. **Store listing** bharo: short description, full description, screenshots (phone + optional tablet).
6. **Content rating:** questionnaire bhar ke rating le lo.
7. **Privacy policy:** agar app data collect karti hai to policy URL zaroori hai (hosted page ka link do).
8. **Target audience:** age group choose karo.
9. Sab sections complete karke **Submit for review** karo.

---

## 5. Version update (jab naya release dena ho)

`pubspec.yaml` mein:

```yaml
version: 1.0.0+1   # 1.0.0 = versionName, 1 = versionCode
```

Nayi release ke liye:
- **versionName** badhao (e.g. `1.0.1`), aur
- **versionCode** (plus ke baad wala number) hamesha purane se zyada hona chahiye (e.g. `1.0.0+2`).

Phir dubara:

```bash
flutter build appbundle
```

Naya `app-release.aab` Play Console par nayi release ke tor par upload karo.

---

## Summary

| Step | Kya karna hai |
|------|----------------|
| 1 | `android/` mein keystore banao (`upload-keystore.jks`), backup lo |
| 2 | `android/key.properties` banao (example se copy karke values bharo) |
| 3 | `flutter build appbundle` chalao |
| 4 | `app-release.aab` ko Play Console par upload karo, listing + policy + rating complete karo |

Agar `key.properties` nahi hai to release build debug signing use karega (local test ke liye chal jata hai), lekin **Play Store upload ke liye `key.properties` aur keystore zaroor set karo**.
