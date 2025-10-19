//
//  ContentView.swift
//  KanWa
//  Drill: Nasikh + Case Forms (رفع/نصب/جر)
//  Updated by ChatGPT on 17/10/2025

import SwiftUI

struct ContentView: View {
    @State private var state = QuizState()

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Header()

                Spacer()

                LiveSentenceView(
                    verb: state.liveComponents.verb,
                    mubtadaTokens: state.mubtadaTokensForDisplay,
                    selectedMubtadaIndex: state.selectedMubtadaIndex,
                    onSelectMubtadaIndex: { state.selectedMubtadaIndex = $0 },
                    khabarTokens: state.khabarTokensForDisplay,
                    selectedKhabarIndex: state.selectedKhabarIndex,
                    onSelectKhabarIndex: { state.selectedKhabarIndex = $0 },
                    mubtadaColor: (state.requiresMubtadaPick ? (state.selectedMubtadaIndex == 0) : (state.selectedMubtadaCase != nil)) ? .blue : .primary,
                    khabarColor: (state.requiresKhabarPick ? (state.selectedKhabarIndex == 0) : (state.selectedKhabarCase != nil)) ? .green : .primary
                )
                .frame(maxHeight: .infinity, alignment: .center)

                Spacer()

                VerbPicker(selected: $state.selectedVerb)
                Toggle("التحديد أولًا ثم الإعراب (وضع خطوتين)", isOn: $state.twoStepMode)
                    .tint(.accentColor)

                // === Step Gate (Mubtada first) ===
                if state.twoStepMode {
                    // الخطوة 1: لا تُظهر أي صيغ حتى يُحدِّد الطالب المبتدأ
                    if state.requiresMubtadaPick && state.selectedMubtadaIndex == nil {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("اختر المبتدأ أولاً بالضغط على الكلمة الصحيحة في الجملة أعلاه، ثم ستظهر لك صيغ المبتدأ")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        // بعد تحديد المبتدأ، تظهر صيغ المبتدأ
                        VStack(alignment: .leading, spacing: 6) {
                            FormsSection(
                                title: "اختر صيغة المبتدأ الصحيحة",
                                forms: state.selectedMubtadaTokenForms,
                                selected: $state.selectedMubtadaCase
                            )
                        }

                        // صيغ الخبر لا تُعرض إلا بعد تعيين الخبر إن كان مركّبًا
                        VStack(alignment: .leading, spacing: 6) {
                            if state.requiresKhabarPick && state.selectedKhabarIndex == nil {
                                Text("عيّن الخبر أولاً بالضغط على الكلمة الصحيحة في الجملة أعلاه")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            if !state.requiresKhabarPick || state.selectedKhabarIndex != nil {
                                FormsSection(
                                    title: "اختر صيغة الخبر الصحيحة",
                                    forms: state.selectedKhabarTokenForms,
                                    selected: $state.selectedKhabarCase
                                )
                            }
                        }
                    }
                } else {
                    // السلوك السابق: عرض كل قسم بشروطه المعتادة
                    VStack(alignment: .leading, spacing: 6) {
                        if state.requiresMubtadaPick && state.selectedMubtadaIndex == nil {
                            Text("عيّن المبتدأ أولاً بالضغط على الكلمة الصحيحة في الجملة أعلاه")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        if !state.requiresMubtadaPick || state.selectedMubtadaIndex != nil {
                            FormsSection(
                                title: "اختر صيغة المبتدأ الصحيحة",
                                forms: state.selectedMubtadaTokenForms,
                                selected: $state.selectedMubtadaCase
                            )
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        if state.requiresKhabarPick && state.selectedKhabarIndex == nil {
                            Text("عيّن الخبر أولاً بالضغط على الكلمة الصحيحة في الجملة أعلاه")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        if !state.requiresKhabarPick || state.selectedKhabarIndex != nil {
                            FormsSection(
                                title: "اختر صيغة الخبر الصحيحة",
                                forms: state.selectedKhabarTokenForms,
                                selected: $state.selectedKhabarCase
                            )
                        }
                    }
                }

                ActionBar(state: $state)

                if let fb = state.feedbackText {
                    FeedbackView(text: fb, success: state.lastCheckWasSuccess)
                }

                FooterView()
                Spacer(minLength: 10)
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .navigationTitle("كان وأخواتها")
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

// MARK: - Models
struct WordForms {
    let marfuu: String
    let mansuub: String
    let majruur: String
}

struct QuizItem: Identifiable {
    let id = UUID()
    let mubtada: WordForms
    let khabar: WordForms
    /// للتوضيح نعرض الجملة الأصلية (مبتدأ مرفوع + خبر مرفوع)
    var baseSentence: String { "\(mubtada.marfuu) \(khabar.marfuu)" }
}

enum Nasikh: String, CaseIterable, Identifiable {
    case kana = "كان"
    case sara = "صار"
    case laysa = "ليس"
    var id: String { rawValue }
}

enum I3rabCase: String, CaseIterable, Identifiable {
    case marfuu = "مرفوع"
    case mansuub = "منصوب"
    case majruur = "مجرور"
    var id: String { rawValue }
}

struct QuizState {
    var twoStepMode: Bool = true // وضع خطوتين: يحدد المبتدأ والخبر أولًا ثم يختار الصيغ
    var liveComponents: (verb: String?, mub: String, khab: String) {
        let m = form(for: selectedMubtadaCase, forms: currentItem.mubtada)
        let k = form(for: selectedKhabarCase, forms: currentItem.khabar)
        if let v = selectedVerb {
            let fem = isFeminine(m)
            let conj = conjugate(v, feminine: fem)
            return (conj, m, k)
        } else {
            return (nil, m, k)
        }
    }

    private func isFeminine(_ word: String) -> Bool {
        // مؤشرات مبسطة للمؤنث: تاء مربوطة أو جمع مؤنث سالم "ـات"
        // إزالة العلامات التشكيلية عمومًا (Marks) حتى لا تُربك الفحص
        let stripped = word.replacingOccurrences(of: "\\p{M}", with: "", options: .regularExpression)
        return stripped.contains("ة") || stripped.contains("ات")
    }

    private func conjugate(_ verb: Nasikh, feminine: Bool) -> String {
        switch verb {
        case .kana:  return feminine ? "كانت" : "كان"
        case .sara:  return feminine ? "صارت" : "صار"
        case .laysa: return feminine ? "ليست" : "ليس"
        }
    }
    // بنك جُمل: اضفنا تصريفات ظاهرة لكل كلمة
    let items: [QuizItem] = [
        // === جُمَل من كلمتين (مبتدأ + خبر) ===
        QuizItem(
            mubtada: .init(marfuu: "الوَلَدُ", mansuub: "الوَلَدَ", majruur: "الوَلَدِ"),
            khabar:  .init(marfuu: "ذكيٌّ", mansuub: "ذكيًّا", majruur: "ذكيٍّ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الطالبةُ", mansuub: "الطالبةَ", majruur: "الطالبةِ"),
            khabar:  .init(marfuu: "ناجحةٌ", mansuub: "ناجحةً", majruur: "ناجحةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الجوُّ", mansuub: "الجوَّ", majruur: "الجوِّ"),
            khabar:  .init(marfuu: "جميلٌ", mansuub: "جميلًا", majruur: "جميلٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "المعلِّمُ", mansuub: "المعلِّمَ", majruur: "المعلِّمِ"),
            khabar:  .init(marfuu: "خبيرٌ", mansuub: "خبيرًا", majruur: "خبيرٍ")
        ),

        // === جُمَل من ثلاث كلمات (مبتدأ مكوَّن من كلمتين + خبر كلمة) ===
        QuizItem(
            mubtada: .init(marfuu: "الطالبُ النشيطُ", mansuub: "الطالبَ النشيطَ", majruur: "الطالبِ النشيطِ"),
            khabar:  .init(marfuu: "متفوّقٌ", mansuub: "متفوّقًا", majruur: "متفوّقٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الطالبةُ المجتهدةُ", mansuub: "الطالبةَ المجتهدةَ", majruur: "الطالبةِ المجتهدةِ"),
            khabar:  .init(marfuu: "متفوّقةٌ", mansuub: "متفوّقةً", majruur: "متفوّقةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الحديقةُ الكبيرةُ", mansuub: "الحديقةَ الكبيرةَ", majruur: "الحديقةِ الكبيرةِ"),
            khabar:  .init(marfuu: "نظيفةٌ", mansuub: "نظيفةً", majruur: "نظيفةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "القمرُ البديعُ", mansuub: "القمرَ البديعَ", majruur: "القمرِ البديعِ"),
            khabar:  .init(marfuu: "مُضيءٌ", mansuub: "مُضيئًا", majruur: "مُضيءٍ")
        ),

        // === جُمَل من أربع كلمات (مبتدأ كلمتان + خبر كلمتان) ===
        QuizItem(
            mubtada: .init(marfuu: "الطالبُ النشيطُ", mansuub: "الطالبَ النشيطَ", majruur: "الطالبِ النشيطِ"),
            khabar:  .init(marfuu: "كثيرٌ النشاطِ", mansuub: "كثيرًا النشاطَ", majruur: "كثيرٍ النشاطِ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الطالبةُ المجتهدةُ", mansuub: "الطالبةَ المجتهدةَ", majruur: "الطالبةِ المجتهدةِ"),
            khabar:  .init(marfuu: "رفيعةٌ الأخلاقِ", mansuub: "رفيعةً الأخلاقَ", majruur: "رفيعةٍ الأخلاقِ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "المدينةُ الواسعةُ", mansuub: "المدينةَ الواسعةَ", majruur: "المدينةِ الواسعةِ"),
            khabar:  .init(marfuu: "جميلةٌ المناظرِ", mansuub: "جميلةً المناظرَ", majruur: "جميلةٍ المناظرِ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "المعلِّمُ الخبيرُ", mansuub: "المعلِّمَ الخبيرَ", majruur: "المعلِّمِ الخبيرِ"),
            khabar:  .init(marfuu: "قويٌّ التأثيرِ", mansuub: "قويًّا التأثيرَ", majruur: "قويٍّ التأثيرِ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الطالبُ", mansuub: "الطالبَ", majruur: "الطالبِ"),
            khabar:  .init(marfuu: "مُجتهدٌ", mansuub: "مُجتهدًا", majruur: "مُجتهدٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الطالبةُ", mansuub: "الطالبةَ", majruur: "الطالبةِ"),
            khabar:  .init(marfuu: "مُجتهدةٌ", mansuub: "مُجتهدةً", majruur: "مُجتهدةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "المعلِّمُ", mansuub: "المعلِّمَ", majruur: "المعلِّمِ"),
            khabar:  .init(marfuu: "ماهِرٌ", mansuub: "ماهِرًا", majruur: "ماهِرٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "المعلِّمةُ", mansuub: "المعلِّمةَ", majruur: "المعلِّمةِ"),
            khabar:  .init(marfuu: "ماهِرةٌ", mansuub: "ماهِرةً", majruur: "ماهِرةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "المديرُ", mansuub: "المديرَ", majruur: "المديرِ"),
            khabar:  .init(marfuu: "نشيطٌ", mansuub: "نشيطًا", majruur: "نشيطٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "العِلمُ", mansuub: "العِلمَ", majruur: "العِلمِ"),
            khabar:  .init(marfuu: "نافِعٌ", mansuub: "نافِعًا", majruur: "نافِعٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الصديقُ", mansuub: "الصديقَ", majruur: "الصديقِ"),
            khabar:  .init(marfuu: "مُخلِصٌ", mansuub: "مُخلِصًا", majruur: "مُخلِصٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "المطرُ", mansuub: "المطرَ", majruur: "المطرِ"),
            khabar:  .init(marfuu: "غزيرٌ", mansuub: "غزيرًا", majruur: "غزيرٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الطَّقسُ", mansuub: "الطَّقسَ", majruur: "الطَّقسِ"),
            khabar:  .init(marfuu: "معتدلٌ", mansuub: "معتدلًا", majruur: "معتدلٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "البيتُ", mansuub: "البيتَ", majruur: "البيتِ"),
            khabar:  .init(marfuu: "نظيفٌ", mansuub: "نظيفًا", majruur: "نظيفٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "المدرسةُ", mansuub: "المدرسةَ", majruur: "المدرسةِ"),
            khabar:  .init(marfuu: "جميلةٌ", mansuub: "جميلةً", majruur: "جميلةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الحديقةُ", mansuub: "الحديقةَ", majruur: "الحديقةِ"),
            khabar:  .init(marfuu: "واسعةٌ", mansuub: "واسعةً", majruur: "واسعةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الطريقُ", mansuub: "الطريقَ", majruur: "الطريقِ"),
            khabar:  .init(marfuu: "طويلٌ", mansuub: "طويلًا", majruur: "طويلٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "القمرُ", mansuub: "القمرَ", majruur: "القمرِ"),
            khabar:  .init(marfuu: "مُضيءٌ", mansuub: "مُضيئًا", majruur: "مُضيءٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الشمسُ", mansuub: "الشمسَ", majruur: "الشمسِ"),
            khabar:  .init(marfuu: "ساطعةٌ", mansuub: "ساطعةً", majruur: "ساطعةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "البحرُ", mansuub: "البحرَ", majruur: "البحرِ"),
            khabar:  .init(marfuu: "واسعٌ", mansuub: "واسعًا", majruur: "واسعٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "السوقُ", mansuub: "السوقَ", majruur: "السوقِ"),
            khabar:  .init(marfuu: "مزدحمٌ", mansuub: "مزدحمًا", majruur: "مزدحمٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "المريضُ", mansuub: "المريضَ", majruur: "المريضِ"),
            khabar:  .init(marfuu: "مُتعبٌ", mansuub: "مُتعبًا", majruur: "مُتعبٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الطبيبُ", mansuub: "الطبيبَ", majruur: "الطبيبِ"),
            khabar:  .init(marfuu: "ماهِرٌ", mansuub: "ماهِرًا", majruur: "ماهِرٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "المهندسُ", mansuub: "المهندسَ", majruur: "المهندسِ"),
            khabar:  .init(marfuu: "مُبدِعٌ", mansuub: "مُبدِعًا", majruur: "مُبدِعٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "المزارعُ", mansuub: "المزارعَ", majruur: "المزارعِ"),
            khabar:  .init(marfuu: "مُجتهدٌ", mansuub: "مُجتهدًا", majruur: "مُجتهدٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "التلميذُ", mansuub: "التلميذَ", majruur: "التلميذِ"),
            khabar:  .init(marfuu: "مُؤدَّبٌ", mansuub: "مُؤدَّبًا", majruur: "مُؤدَّبٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "العملُ", mansuub: "العملَ", majruur: "العملِ"),
            khabar:  .init(marfuu: "مُباركٌ", mansuub: "مُباركًا", majruur: "مُباركٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "النِّظامُ", mansuub: "النِّظامَ", majruur: "النِّظامِ"),
            khabar:  .init(marfuu: "مهمٌّ", mansuub: "مهمًّا", majruur: "مهمٍّ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الأدبُ", mansuub: "الأدبَ", majruur: "الأدبِ"),
            khabar:  .init(marfuu: "رفيعٌ", mansuub: "رفيعًا", majruur: "رفيعٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الصِّدقُ", mansuub: "الصِّدقَ", majruur: "الصِّدقِ"),
            khabar:  .init(marfuu: "نجاةٌ", mansuub: "نجاةً", majruur: "نجاةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "النَّجاحُ", mansuub: "النَّجاحَ", majruur: "النَّجاحِ"),
            khabar:  .init(marfuu: "قريبٌ", mansuub: "قريبًا", majruur: "قريبٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الفشلُ", mansuub: "الفشلَ", majruur: "الفشلِ"),
            khabar:  .init(marfuu: "بعيدٌ", mansuub: "بعيدًا", majruur: "بعيدٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "التعاونُ", mansuub: "التعاونَ", majruur: "التعاونِ"),
            khabar:  .init(marfuu: "مفيدٌ", mansuub: "مفيدًا", majruur: "مفيدٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الإبداعُ", mansuub: "الإبداعَ", majruur: "الإبداعِ"),
            khabar:  .init(marfuu: "مطلوبٌ", mansuub: "مطلوبًا", majruur: "مطلوبٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "التَّفكيرُ", mansuub: "التَّفكيرَ", majruur: "التَّفكيرِ"),
            khabar:  .init(marfuu: "سليمٌ", mansuub: "سليمًا", majruur: "سليمٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "القِراءةُ", mansuub: "القِراءةَ", majruur: "القِراءةِ"),
            khabar:  .init(marfuu: "ممتعةٌ", mansuub: "ممتعةً", majruur: "ممتعةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الكتابةُ", mansuub: "الكتابةَ", majruur: "الكتابةِ"),
            khabar:  .init(marfuu: "سهلةٌ", mansuub: "سهلةً", majruur: "سهلةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الحِسابُ", mansuub: "الحِسابَ", majruur: "الحِسابِ"),
            khabar:  .init(marfuu: "يسيرٌ", mansuub: "يسيرًا", majruur: "يسيرٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الرَّسمُ", mansuub: "الرَّسمَ", majruur: "الرَّسمِ"),
            khabar:  .init(marfuu: "جميلٌ", mansuub: "جميلًا", majruur: "جميلٍ")
        ),
        // جمل مناسبة للأفعال الناسخة (مبتدأ وخبر من ثلاث أو أربع كلمات)
        QuizItem(
            mubtada: .init(marfuu: "الطالبُ المجتهدُ", mansuub: "الطالبَ المجتهدَ", majruur: "الطالبِ المجتهدِ"),
            khabar:  .init(marfuu: "محبوبٌ", mansuub: "محبوبًا", majruur: "محبوبٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الطالبةُ الذكيّةُ", mansuub: "الطالبةَ الذكيّةَ", majruur: "الطالبةِ الذكيّةِ"),
            khabar:  .init(marfuu: "سريعةُ الفهمِ", mansuub: "سريعةَ الفهمِ", majruur: "سريعةِ الفهمِ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "العملُ الجماعيُّ", mansuub: "العملَ الجماعيَّ", majruur: "العملِ الجماعيِّ"),
            khabar:  .init(marfuu: "مفيدٌ للتقدّمِ", mansuub: "مفيدًا للتقدّمِ", majruur: "مفيدٍ للتقدّمِ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "المدرسةُ الجميلةُ", mansuub: "المدرسةَ الجميلةَ", majruur: "المدرسةِ الجميلةِ"),
            khabar:  .init(marfuu: "تزدانُ بالزهورِ", mansuub: "تزدانَ بالزهورِ", majruur: "تزدانِ بالزهورِ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الوقتُ المناسبُ", mansuub: "الوقتَ المناسبَ", majruur: "الوقتِ المناسبِ"),
            khabar:  .init(marfuu: "سببٌ للنجاحِ", mansuub: "سببًا للنجاحِ", majruur: "سببٍ للنجاحِ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الصديقُ الصالحُ", mansuub: "الصديقَ الصالحَ", majruur: "الصديقِ الصالحِ"),
            khabar:  .init(marfuu: "عونٌ في الحياةِ", mansuub: "عونًا في الحياةِ", majruur: "عونٍ في الحياةِ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "المعلمةُ الفاضلةُ", mansuub: "المعلمةَ الفاضلةَ", majruur: "المعلمةِ الفاضلةِ"),
            khabar:  .init(marfuu: "قدوةٌ للطالباتِ", mansuub: "قدوةً للطالباتِ", majruur: "قدوةٍ للطالباتِ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الوالدانِ الكريمانِ", mansuub: "الوالدَيْنِ الكريميْنِ", majruur: "الوالدَيْنِ الكريميْنِ"),
            khabar:  .init(marfuu: "نعمةٌ من اللهِ", mansuub: "نعمةً من اللهِ", majruur: "نعمةٍ من اللهِ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الجارُ", mansuub: "الجارَ", majruur: "الجارِ"),
            khabar:  .init(marfuu: "كريمٌ", mansuub: "كريمًا", majruur: "كريمٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "المعملُ", mansuub: "المعملَ", majruur: "المعملِ"),
            khabar:  .init(marfuu: "نظيفٌ", mansuub: "نظيفًا", majruur: "نظيفٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "المختبرُ", mansuub: "المختبرَ", majruur: "المختبرِ"),
            khabar:  .init(marfuu: "مُجهَّزٌ", mansuub: "مُجهَّزًا", majruur: "مُجهَّزٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الفريقُ", mansuub: "الفريقَ", majruur: "الفريقِ"),
            khabar:  .init(marfuu: "مُتَّحدٌ", mansuub: "مُتَّحدًا", majruur: "مُتَّحدٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الصَّفُّ", mansuub: "الصَّفَّ", majruur: "الصَّفِّ"),
            khabar:  .init(marfuu: "مُرتَّبٌ", mansuub: "مُرتَّبًا", majruur: "مُرتَّبٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "القَلبُ", mansuub: "القَلبَ", majruur: "القَلبِ"),
            khabar:  .init(marfuu: "سليمٌ", mansuub: "سليمًا", majruur: "سليمٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "العَقلُ", mansuub: "العَقلَ", majruur: "العَقلِ"),
            khabar:  .init(marfuu: "راجحٌ", mansuub: "راجحًا", majruur: "راجحٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الصَّباحُ", mansuub: "الصَّباحَ", majruur: "الصَّباحِ"),
            khabar:  .init(marfuu: "مُشرقٌ", mansuub: "مُشرقًا", majruur: "مُشرقٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "المَساءُ", mansuub: "المَساءَ", majruur: "المَساءِ"),
            khabar:  .init(marfuu: "هادئٌ", mansuub: "هادئًا", majruur: "هادئٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الهَواءُ", mansuub: "الهَواءَ", majruur: "الهَواءِ"),
            khabar:  .init(marfuu: "نقيٌّ", mansuub: "نقيًّا", majruur: "نقيٍّ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الماءُ", mansuub: "الماءَ", majruur: "الماءِ"),
            khabar:  .init(marfuu: "صافٍ", mansuub: "صافيًا", majruur: "صافٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الغذاءُ", mansuub: "الغذاءَ", majruur: "الغذاءِ"),
            khabar:  .init(marfuu: "صِحّيٌّ", mansuub: "صِحّيًّا", majruur: "صِحّيٍّ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الجِسمُ", mansuub: "الجِسمَ", majruur: "الجِسمِ"),
            khabar:  .init(marfuu: "قويٌّ", mansuub: "قويًّا", majruur: "قويٍّ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "القِيمُ", mansuub: "القِيمَ", majruur: "القِيمِ"),
            khabar:  .init(marfuu: "ساميةٌ", mansuub: "ساميةً", majruur: "ساميةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الأخلاقُ", mansuub: "الأخلاقَ", majruur: "الأخلاقِ"),
            khabar:  .init(marfuu: "كريمةٌ", mansuub: "كريمةً", majruur: "كريمةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الطُّلابُ", mansuub: "الطُّلابَ", majruur: "الطُّلابِ"),
            khabar:  .init(marfuu: "حاضرونَ", mansuub: "حاضرينَ", majruur: "حاضرينَ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "المُعلماتُ", mansuub: "المُعلماتِ", majruur: "المُعلماتِ"),
            khabar:  .init(marfuu: "مُجتهداتٌ", mansuub: "مُجتهداتٍ", majruur: "مُجتهداتٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الحدودُ", mansuub: "الحدودَ", majruur: "الحدودِ"),
            khabar:  .init(marfuu: "آمِنةٌ", mansuub: "آمِنةً", majruur: "آمِنةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الطرقُ", mansuub: "الطرقَ", majruur: "الطرقِ"),
            khabar:  .init(marfuu: "سالكةٌ", mansuub: "سالكةً", majruur: "سالكةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الخيراتُ", mansuub: "الخيراتَ", majruur: "الخيراتِ"),
            khabar:  .init(marfuu: "كثيرةٌ", mansuub: "كثيرةً", majruur: "كثيرةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الزهورُ", mansuub: "الزهورَ", majruur: "الزهورِ"),
            khabar:  .init(marfuu: "متفتحةٌ", mansuub: "متفتحةً", majruur: "متفتحةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الأوراقُ", mansuub: "الأوراقَ", majruur: "الأوراقِ"),
            khabar:  .init(marfuu: "مرتبةٌ", mansuub: "مرتبةً", majruur: "مرتبةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الأجهزةُ", mansuub: "الأجهزةَ", majruur: "الأجهزةِ"),
            khabar:  .init(marfuu: "جاهزةٌ", mansuub: "جاهزةً", majruur: "جاهزةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "البرامجُ", mansuub: "البرامجَ", majruur: "البرامجِ"),
            khabar:  .init(marfuu: "مُحدَّثةٌ", mansuub: "مُحدَّثةً", majruur: "مُحدَّثةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الخطةُ", mansuub: "الخطةَ", majruur: "الخطةِ"),
            khabar:  .init(marfuu: "واضحةٌ", mansuub: "واضحةً", majruur: "واضحةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الرؤيةُ", mansuub: "الرؤيةَ", majruur: "الرؤيةِ"),
            khabar:  .init(marfuu: "سديدةٌ", mansuub: "سديدةً", majruur: "سديدةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "المهمةُ", mansuub: "المهمةَ", majruur: "المهمةِ"),
            khabar:  .init(marfuu: "مُنجزةٌ", mansuub: "مُنجزةً", majruur: "مُنجزةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الفِكرةُ", mansuub: "الفِكرةَ", majruur: "الفِكرةِ"),
            khabar:  .init(marfuu: "جيّدةٌ", mansuub: "جيّدةً", majruur: "جيّدةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "القِصَّةُ", mansuub: "القِصَّةَ", majruur: "القِصَّةِ"),
            khabar:  .init(marfuu: "ممتعةٌ", mansuub: "ممتعةً", majruur: "ممتعةٍ")
        ),
        QuizItem(
            mubtada: .init(marfuu: "الصُّورةُ", mansuub: "الصُّورةَ", majruur: "الصُّورةِ"),
            khabar:  .init(marfuu: "واضحةٌ", mansuub: "واضحةً", majruur: "واضحةٍ")
        )
    ]

    var index: Int = 0
    var selectedVerb: Nasikh? = nil
    var selectedMubtadaCase: I3rabCase? = nil
    var selectedKhabarCase: I3rabCase? = nil
    var selectedMubtadaIndex: Int? = nil
    var selectedKhabarIndex: Int? = nil

    // Helpers to build displayable forms/tokens
    var mubtadaFormForDisplay: String { form(for: selectedMubtadaCase, forms: currentItem.mubtada) }
    var khabarFormForDisplay: String { form(for: selectedKhabarCase, forms: currentItem.khabar) }
    var mubtadaTokensForDisplay: [String] { mubtadaFormForDisplay.split(separator: " ").map(String.init) }
    var requiresMubtadaPick: Bool { mubtadaTokensForDisplay.count > 1 }
    var khabarTokensForDisplay: [String] { khabarFormForDisplay.split(separator: " ").map(String.init) }
    var requiresKhabarPick: Bool { khabarTokensForDisplay.count > 1 }

    var feedbackText: String? = nil
    var lastCheckWasSuccess: Bool = false

    var currentItem: QuizItem { items[index] }
    var displayBaseSentence: String { currentItem.baseSentence }

    var displayLiveSentence: String {
        let m = form(for: selectedMubtadaCase, forms: currentItem.mubtada) // default مرفوع إذا لا اختيار
        let k = form(for: selectedKhabarCase, forms: currentItem.khabar)   // default مرفوع إذا لا اختيار
        let verb = selectedVerb?.rawValue ?? ""
        let core = "\(m) \(k)"
        return verb.isEmpty ? core : "\(verb) \(core)"
    }

    private func form(for c: I3rabCase?, forms: WordForms) -> String {
        switch c ?? .marfuu {
        case .marfuu: return forms.marfuu
        case .mansuub: return forms.mansuub
        case .majruur: return forms.majruur
        }
    }

    private func tokenWordForms(for wf: WordForms, index: Int) -> WordForms {
        let mTokens = wf.marfuu.split(separator: " ").map(String.init)
        let aTokens = wf.mansuub.split(separator: " ").map(String.init)
        let jTokens = wf.majruur.split(separator: " ").map(String.init)
        let i = min(index, max(mTokens.count, 1) - 1)
        let m = i < mTokens.count ? mTokens[i] : wf.marfuu
        let a = i < aTokens.count ? aTokens[i] : wf.mansuub
        let j = i < jTokens.count ? jTokens[i] : wf.majruur
        return WordForms(marfuu: m, mansuub: a, majruur: j)
    }

    var selectedMubtadaTokenForms: WordForms {
        if let idx = selectedMubtadaIndex { return tokenWordForms(for: currentItem.mubtada, index: idx) }
        return tokenWordForms(for: currentItem.mubtada, index: 0)
    }

    var selectedKhabarTokenForms: WordForms {
        if let idx = selectedKhabarIndex { return tokenWordForms(for: currentItem.khabar, index: idx) }
        return tokenWordForms(for: currentItem.khabar, index: 0)
    }

    var isAnswerComplete: Bool {
        let base = selectedVerb != nil && selectedMubtadaCase != nil && selectedKhabarCase != nil
        let needM = requiresMubtadaPick
        let needK = requiresKhabarPick
        if needM || needK {
            return base && (!needM || selectedMubtadaIndex != nil) && (!needK || selectedKhabarIndex != nil)
        }
        return base
    }

    // القاعدة الصحيحة: بعد (كان/صار/ليس): اسمها مرفوع، خبرها منصوب
    var expectedMubtada: I3rabCase { .marfuu }
    var expectedKhabar: I3rabCase { .mansuub }

    mutating func checkAnswer() {
        guard isAnswerComplete else {
            feedbackText = "اختر الفعل وصيغتي المبتدأ والخبر أولًا."
            lastCheckWasSuccess = false
            return
        }
        let okM = (selectedMubtadaCase == expectedMubtada)
        let okK = (selectedKhabarCase == expectedKhabar)
        let okPickMub: Bool = {
            if requiresMubtadaPick { return selectedMubtadaIndex == 0 }
            return true
        }()
        let okPickKhab: Bool = {
            if requiresKhabarPick { return selectedKhabarIndex == 0 }
            return true
        }()
        if okM && okK && okPickMub && okPickKhab {
            feedbackText = "أحسنت! بعد (\(selectedVerb!.rawValue)): المبتدأ مرفوع والخبر منصوب."
            lastCheckWasSuccess = true
        } else {
            var hints: [String] = []
            if requiresMubtadaPick && !okPickMub { hints.append("عيّن المبتدأ: أول كلمة في الجملة الاسمية") }
            if requiresKhabarPick && !okPickKhab { hints.append("عيّن الخبر: أول كلمة من التركيب الخبري") }
            if !okM { hints.append("المبتدأ الصحيح: مرفوع") }
            if !okK { hints.append("الخبر الصحيح: منصوب") }
            feedbackText = "تحقق مرة أخرى: " + hints.joined(separator: "، ") + "."
            lastCheckWasSuccess = false
        }
    }

    mutating func next() {
        guard lastCheckWasSuccess else { return }
        if index + 1 < items.count {
            index += 1
        } else {
            index = 0
            feedbackText = "انتهت الجمل. أعدنا البداية."
        }
        // إعادة التهيئة
        selectedVerb = nil
        selectedMubtadaCase = nil
        selectedKhabarCase = nil
        selectedMubtadaIndex = nil
        selectedKhabarIndex = nil
        lastCheckWasSuccess = false
    }
}

// MARK: - Views
struct Header: View {
    var body: some View {
        VStack(spacing: 4) {
            Text("تدريب: اختيار الفعل الناسخ وصيغتي المبتدأ والخبر")
                .font(.title3).bold()
            Text("اختر الفعل والصيغ؛ تتحدث الجملة فورًا: الأصل مرفوع/مرفوع، وبعد الناسخ الصحيح: المبتدأ مرفوع والخبر منصوب")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}

struct SentenceCard: View {
    let sentence: String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("الجملة الأصلية", systemImage: "textformat")
                .font(.headline)
            Text(sentence)
                .font(.title2)
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color(.systemGray6)))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct VerbPicker: View {
    @Binding var selected: Nasikh?
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("اختر الفعل الناسخ", systemImage: "list.bullet")
                .font(.headline)
            HStack {
                ForEach(Nasikh.allCases) { v in
                    Button(action: { selected = v }) {
                        Text(v.rawValue)
                            .padding(.vertical, 10)
                            .padding(.horizontal, 16)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(selected == v ? Color.accentColor.opacity(0.2) : Color(.systemGray6))
                            )
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct FormsSection: View {
    let title: String
    let forms: WordForms
    @Binding var selected: I3rabCase?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            HStack(spacing: 10) {
                FormChip(label: forms.marfuu, isSelected: selected == .marfuu) {
                    selected = .marfuu
                }
                FormChip(label: forms.mansuub, isSelected: selected == .mansuub) {
                    selected = .mansuub
                }
                FormChip(label: forms.majruur, isSelected: selected == .majruur) {
                    selected = .majruur
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct FormChip: View {
    let label: String
    let isSelected: Bool
    let onTap: () -> Void
    var body: some View {
        Button(action: onTap) {
            Text(label)
                .font(.title3)
                .padding(.vertical, 8)
                .padding(.horizontal, 12)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(isSelected ? Color.accentColor.opacity(0.25) : Color(.systemGray6))
                )
        }
    }
}


struct LiveSentenceView: View {
    let verb: String?
    let mubtadaTokens: [String]
    let selectedMubtadaIndex: Int?
    let onSelectMubtadaIndex: (Int) -> Void
    let khabarTokens: [String]
    let selectedKhabarIndex: Int?
    let onSelectKhabarIndex: (Int) -> Void
    var mubtadaColor: Color = .blue
    var khabarColor: Color = .green

    var body: some View {
        VStack(alignment: .center, spacing: 8) {
            Label("الجملة (تتحدث فورًا)", systemImage: "sparkles")
                .font(.headline)
            HStack(spacing: 6) {
                if let v = verb {
                    Text(v)
                        .foregroundColor(.red)
                }
                ForEach(Array(mubtadaTokens.enumerated()), id: \.offset) { idx, tok in
                    Button(action: { onSelectMubtadaIndex(idx) }) {
                        Text(tok)
                            .foregroundColor(selectedMubtadaIndex == idx ? mubtadaColor : .primary)
                            .underline(selectedMubtadaIndex == idx)
                    }
                    .buttonStyle(.plain)
                }
                ForEach(Array(khabarTokens.enumerated()), id: \.offset) { idx, tok in
                    Button(action: { onSelectKhabarIndex(idx) }) {
                        Text(tok)
                            .foregroundColor(selectedKhabarIndex == idx ? khabarColor : .primary)
                            .underline(selectedKhabarIndex == idx)
                    }
                    .buttonStyle(.plain)
                }
            }
            .font(.system(size: 40, weight: .medium))
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color(.systemGray6)))
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }
}

struct ActionBar: View {
    @Binding var state: QuizState
    var body: some View {
        HStack(spacing: 12) {
            Button("تحقّق") { state.checkAnswer() }
                .buttonStyle(.borderedProminent)
                .disabled(!state.isAnswerComplete)

            Button("التالي") { state.next() }
                .buttonStyle(.bordered)
                .disabled(!state.lastCheckWasSuccess)
        }
    }
}

struct FeedbackView: View {
    let text: String
    let success: Bool
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: success ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                .foregroundStyle(success ? .green : .orange)
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(success ? Color.green.opacity(0.12) : Color.orange.opacity(0.12))
        )
    }
}


struct FooterView: View {
    var body: some View {
        Text("إعداد وتطوير الأستاذ : يحيى بن محمد الدريبي")
            .font(.footnote)
            .foregroundColor(.secondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.top, 8)
            .padding(.bottom, 4)
    }
}

#Preview {
    ContentView()
        .environment(\.layoutDirection, .rightToLeft)
}
