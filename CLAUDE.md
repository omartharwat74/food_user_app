# CLAUDE.md: تطبيق المستخدم (Alababk)

**اقرأ [`docs/AGENT_GUIDE.md`](docs/AGENT_GUIDE.md) كامل قبل أي شغل.** هو الدليل التفصيلي للمشروع.
وبعده [`docs/ALABABK_PROGRESS.md`](docs/ALABABK_PROGRESS.md): سجل كل اللي اتعمل، وردود الباك، والمفتوح.
تطبيق المندوب في `C:\Users\hp\StudioProjects\delivery_app_project`، وله `CLAUDE.md` و `docs/AGENT_GUIDE.md` خاصين بيه.

## قواعد ثابتة (من صاحب المشروع)
- **ممنوع أي أمر git بيغيّر حاجة:** لا commit، ولا amend، ولا reset، ولا checkout، ولا branch، ولا stash (ولا stash pop)، ولا push، ولا pull. كل حاجة uncommitted على branch `apis`. مسموح بس اللي بيقرا: status و diff و `show HEAD:path`.
- **ملكش دعوة بـ GitHub خالص.**
- **ما تلمسش الباك، وما تخمّنش شكل أي response.** المصدر: الـ Postman (`Allpostman.postman_collection_2.json`)، أو رد مكتوب من الباك، أو curl على endpoint public بيقرا بس. لو مش معروف، المهمة ⛔ Blocked.
- **القرارات المفتوحة: اسأل، ما تقررش لوحدك.** المحسوم منها في الدليل §13.
- **ما تمسحش أي كود مش مستخدم:** علّم عليه comment في مكانه بـ `// LEGACY (<task>): <السبب>`، والـ imports زيه، وسجّل كل خطوة أول بأول في `docs/ALABABK_PROGRESS.md`.
- **مفاتيح Google Maps أسرار:** مكانها `.env` و `android/local.properties` و `ios/Flutter/Env.xcconfig`. ما تتكتبش في أي مكان تاني وما تتبعتش لحد غير Google.
- **ما تشغّلش على الموبايل** غير لو اتطلب.
- **ما تستخدمش `python`** (stub)، استخدم node أو perl. الملفات CRLF. وما تحطش backticks جوه `node -e` في bash.
- **ما تشغّلش `build_runner`** من غير ما تسأل. عدّل الـ `.g.dart` بإيدك.

## التحقق بعد أي تعديل
- `flutter analyze` لازم يطلّع **17 warning بالظبط** (قدام).
- `flutter test` لازم ينجح كله (201 لحد 2026-12-02).
- بعد تعديل الـ arb: `flutter gen-l10n`.
