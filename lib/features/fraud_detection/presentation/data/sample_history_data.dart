import '../../domain/entities/detection.dart';
import '../models/threat_details_model.dart';

/// Demonstration data injected into the call history list.
///
/// Curated to showcase the full spectrum of risk tiers (safe → suspicious →
/// fraud) with **heavy emphasis on banking-related fraud variants** — the most
/// common Uzbek fraud vector. Each sample carries:
///
///   * A [Detection] (the history row)
///   * A matching [ThreatDetailsModel] returned by [sampleThreatDetailsForNumber]
///     (rich content for the threat details page)
///
/// Samples are identified by `id == null` — that flag is what the history
/// page uses to skip the swipe-to-delete dismissible (no real record to
/// remove from the server). Phone numbers are unique per sample so the
/// details lookup is deterministic.
///
/// Timestamps are computed from `DateTime.now()` at access time so the
/// "X minutes ago" labels stay fresh between sessions.

// ---------------------------------------------------------------------------
// Phone numbers — kept constants so the row and the details look up by the
// same key. Mix of operator prefixes for realism.
// ---------------------------------------------------------------------------
const String _numBankSmsCodePhish = '+998901234567';
const String _numBankCardBlocked = '+998993521188';
const String _numBankFakeAppLink = '+998901817042';
const String _numBankSuspiciousActivity = '+998881133355';
const String _numBankInvestigation = '+998917742091';
const String _numBankCreditOffer = '+998935123089';
const String _numBankLoanCommission = '+998945501232';
const String _numBankAtmPinPhish = '+998901443778';
const String _numBankTransferConfirm = '+998975621122';
const String _numLotteryScam = '+998934478229';
const String _numTechSupportScam = '+998931198855';
const String _numTaxImpersonation = '+998970011505';
const String _numSubscriptionTrap = '+998935562201';
const String _numSafeFamily = '+998901131707';
const String _numSafeColleague = '+998973344123';

// ---------------------------------------------------------------------------
// History rows — all 15 are surfaced in the history list, sorted by
// timestamp descending. New entries should be added here AND in
// [_threatDetailsByNumber] below.
// ---------------------------------------------------------------------------
List<Detection> get sampleHistoryDetections {
  final now = DateTime.now();
  return [
    // === BANKING FRAUD — heavy emphasis ====================================
    Detection(
      id: null,
      number: _numBankSmsCodePhish,
      score: 97,
      reason: "Bank xodimi: SMS kod so'rash + karta blokirovka tahdidi",
      timestamp: now.subtract(const Duration(minutes: 18)),
      durationSeconds: 92,
      callDirection: 'incoming',
      callType: 'incoming',
      contactName: null,
      wasAnswered: true,
    ),
    Detection(
      id: null,
      number: _numBankCardBlocked,
      score: 93,
      reason: "Karta bloklangan deb yolg'on aytib, karta ma'lumotlarini so'rash",
      timestamp: now.subtract(const Duration(hours: 2, minutes: 14)),
      durationSeconds: 145,
      callDirection: 'incoming',
      callType: 'incoming',
      contactName: null,
      wasAnswered: true,
    ),
    Detection(
      id: null,
      number: _numBankAtmPinPhish,
      score: 95,
      reason: "Bank xizmati niqobida ATM PIN-kodi so'rash",
      timestamp: now.subtract(const Duration(hours: 5, minutes: 41)),
      durationSeconds: 64,
      callDirection: 'incoming',
      callType: 'incoming',
      contactName: null,
      wasAnswered: true,
    ),
    Detection(
      id: null,
      number: _numBankInvestigation,
      score: 90,
      reason: "Bank tergov xodimi pretexti — hisob raqami va parol so'rovi",
      timestamp: now.subtract(const Duration(hours: 9)),
      durationSeconds: 218,
      callDirection: 'incoming',
      callType: 'incoming',
      contactName: null,
      wasAnswered: true,
    ),
    Detection(
      id: null,
      number: _numBankSuspiciousActivity,
      score: 86,
      reason: "Shubhali tranzaksiya ogohlantirishi orqali parolingizni so'rash",
      timestamp: now.subtract(const Duration(hours: 14)),
      durationSeconds: 167,
      callDirection: 'incoming',
      callType: 'incoming',
      contactName: null,
      wasAnswered: true,
    ),
    Detection(
      id: null,
      number: _numBankFakeAppLink,
      score: 88,
      reason: "Mobil bank ilovasini 'yangilash' uchun shubhali havola yuborish",
      timestamp: now.subtract(const Duration(days: 1, hours: 3)),
      durationSeconds: 121,
      callDirection: 'incoming',
      callType: 'incoming',
      contactName: null,
      wasAnswered: true,
    ),
    Detection(
      id: null,
      number: _numBankLoanCommission,
      score: 78,
      reason: "Kredit tasdiqlandi deb, oldindan komissiya to'lash so'rovi",
      timestamp: now.subtract(const Duration(days: 1, hours: 8)),
      durationSeconds: 198,
      callDirection: 'incoming',
      callType: 'incoming',
      contactName: null,
      wasAnswered: true,
    ),
    Detection(
      id: null,
      number: _numBankTransferConfirm,
      score: 81,
      reason: "Soxta 'pul o'tkazma' tasdiqlash kodi orqali pul o'g'irlash",
      timestamp: now.subtract(const Duration(days: 2, hours: 6)),
      durationSeconds: 102,
      callDirection: 'incoming',
      callType: 'incoming',
      contactName: null,
      wasAnswered: false,
    ),
    Detection(
      id: null,
      number: _numBankCreditOffer,
      score: 72,
      reason: "'Eksklyuziv' kredit karta taklifi bilan shaxsiy ma'lumot so'rovi",
      timestamp: now.subtract(const Duration(days: 3, hours: 4)),
      durationSeconds: 254,
      callDirection: 'incoming',
      callType: 'incoming',
      contactName: null,
      wasAnswered: true,
    ),

    // === NON-BANKING FRAUD (variety) =======================================
    Detection(
      id: null,
      number: _numTaxImpersonation,
      score: 82,
      reason: "Soliq inspektori imitatsiyasi — qarz va jarima bilan tahdid",
      timestamp: now.subtract(const Duration(days: 1, hours: 18)),
      durationSeconds: 134,
      callDirection: 'incoming',
      callType: 'incoming',
      contactName: null,
      wasAnswered: true,
    ),
    Detection(
      id: null,
      number: _numLotteryScam,
      score: 68,
      reason: "Lotereya yutuqi bilan firibgarlik — 'qayta ishlash to'lovi' so'rovi",
      timestamp: now.subtract(const Duration(days: 2, hours: 11)),
      durationSeconds: 148,
      callDirection: 'incoming',
      callType: 'incoming',
      contactName: null,
      wasAnswered: true,
    ),
    Detection(
      id: null,
      number: _numTechSupportScam,
      score: 64,
      reason: "Microsoft yordami niqobida masofaviy kirish so'rovi",
      timestamp: now.subtract(const Duration(days: 3, hours: 7)),
      durationSeconds: 312,
      callDirection: 'incoming',
      callType: 'incoming',
      contactName: null,
      wasAnswered: true,
    ),

    // === LOW-RISK / SUSPICIOUS ============================================
    Detection(
      id: null,
      number: _numSubscriptionTrap,
      score: 52,
      reason: "Avtomatik obuna uzaytirildi — karta ma'lumotlari 'tekshiruv' uchun",
      timestamp: now.subtract(const Duration(days: 4, hours: 2)),
      durationSeconds: 89,
      callDirection: 'incoming',
      callType: 'incoming',
      contactName: null,
      wasAnswered: false,
    ),

    // === SAFE CALLS ========================================================
    Detection(
      id: null,
      number: _numSafeFamily,
      score: 12,
      reason: "Oddiy oilaviy suhbat",
      timestamp: now.subtract(const Duration(hours: 4)),
      durationSeconds: 348,
      callDirection: 'incoming',
      callType: 'incoming',
      contactName: 'Onam',
      wasAnswered: true,
    ),
    Detection(
      id: null,
      number: _numSafeColleague,
      score: 18,
      reason: "Ish bo'yicha muvofiqlashtirish suhbati",
      timestamp: now.subtract(const Duration(days: 1, hours: 1)),
      durationSeconds: 215,
      callDirection: 'outgoing',
      callType: 'outgoing',
      contactName: 'Akmal (ish)',
      wasAnswered: true,
    ),
  ];
}

/// True when this detection came from the sample dataset (so the UI can
/// skip server-side delete and other real-record-only paths).
bool isSampleDetection(Detection d) =>
    d.id == null && _sampleNumbers.contains(d.number);

const Set<String> _sampleNumbers = {
  _numBankSmsCodePhish,
  _numBankCardBlocked,
  _numBankFakeAppLink,
  _numBankSuspiciousActivity,
  _numBankInvestigation,
  _numBankCreditOffer,
  _numBankLoanCommission,
  _numBankAtmPinPhish,
  _numBankTransferConfirm,
  _numLotteryScam,
  _numTechSupportScam,
  _numTaxImpersonation,
  _numSubscriptionTrap,
  _numSafeFamily,
  _numSafeColleague,
};

/// Return the rich [ThreatDetailsModel] for a sample call, or `null` if the
/// number isn't a sample. The threat-details page consults this so the
/// timeline / AI analysis / keyword matches feel curated rather than
/// auto-generated.
ThreatDetailsModel? sampleThreatDetailsForNumber(
  String phoneNumber,
  Detection detection,
) {
  final builder = _detailsBuildersByNumber[phoneNumber];
  if (builder == null) return null;
  return builder(detection);
}

typedef _DetailsBuilder = ThreatDetailsModel Function(Detection);

final Map<String, _DetailsBuilder> _detailsBuildersByNumber = {
  _numBankSmsCodePhish: _bankSmsCodePhish,
  _numBankCardBlocked: _bankCardBlocked,
  _numBankAtmPinPhish: _bankAtmPinPhish,
  _numBankInvestigation: _bankInvestigation,
  _numBankSuspiciousActivity: _bankSuspiciousActivity,
  _numBankFakeAppLink: _bankFakeAppLink,
  _numBankLoanCommission: _bankLoanCommission,
  _numBankTransferConfirm: _bankTransferConfirm,
  _numBankCreditOffer: _bankCreditOffer,
  _numTaxImpersonation: _taxImpersonation,
  _numLotteryScam: _lotteryScam,
  _numTechSupportScam: _techSupportScam,
  _numSubscriptionTrap: _subscriptionTrap,
  _numSafeFamily: _safeFamily,
  _numSafeColleague: _safeColleague,
};

// ---------------------------------------------------------------------------
// Banking-fraud builders ----------------------------------------------------
// ---------------------------------------------------------------------------

ThreatDetailsModel _bankSmsCodePhish(Detection d) =>
    ThreatDetailsModel.fromDetection(
      d,
      callerName: "Noma'lum (Bank niqobi)",
      callDuration: Duration(seconds: d.durationSeconds),
      location: "Toshkent / Soxtalashtirilgan",
      carrier: 'VoIP xizmati',
      callType: 'Kiruvchi',
      reportedCount: 312,
      riskLevel: 'danger',
      confidence: 0.99,
      warningMessage:
          "DIQQAT: Bank xodimlari HECH QACHON SMS kodingizni so'ramaydi! Bu firibgarlik.",
      transcription:
          "Assalomu alaykum, bu bank xavfsizlik bo'limi. Kartangizdan 1.500.000 so'm yechishga urinish bo'ldi. Tranzaksiyani bekor qilish uchun telefoningizga kelgan 4 xonali SMS kodni hozir ayting, aks holda 1 daqiqadan keyin pul yechib olinadi.",
      flaggedReasons: const [
        "Bank xodimi niqobi",
        "SMS tasdiqlash kodi so'rovi",
        "Shoshilinch xavfsizlik bahonasi",
        "Tahdid orqali bosim",
      ],
      keywordMatches: const [
        KeywordMatch(keyword: 'SMS kod', category: 'security_code_request', weight: 0.99),
        KeywordMatch(keyword: 'bank xavfsizlik', category: 'authority_impersonation', weight: 0.96),
        KeywordMatch(keyword: 'pul yechib olinadi', category: 'financial_threat', weight: 0.93),
      ],
      voiceFeatures: const VoiceFeatures(speakingRate: 175, pitchMean: 220, stressLevel: 88),
      aiAnalysis: AIAnalysis(
        voiceAnalysis: VoiceAnalysis(confidence: 0.96, findings: const [
          'Professional, lekin shoshilinch ohang',
          'Call-markaz fon shovqini',
          'Nutq tezligi suhbatga mos kelmaydi',
        ]),
        contentAnalysis: ContentAnalysis(confidence: 0.99, findings: const [
          "Bank xodimi imitatsiyasi tili",
          "Xavfsizlik bahonasi bilan SMS kod so'rovi",
          "Daqiqalar ichida harakat qilish talabi",
        ]),
        behavioralPatterns: BehavioralPatterns(confidence: 0.97, patterns: const [
          "O'ylashga vaqt bermaslik",
          "Tanlovsiz qaror qabul qilishga undash",
          'Ishonchni qozonishga urinish',
        ]),
      ),
      timelineEvents: _bankTimeline(),
      shouldWarnUser: true,
    );

ThreatDetailsModel _bankCardBlocked(Detection d) =>
    ThreatDetailsModel.fromDetection(
      d,
      callerName: "Noma'lum (Bank niqobi)",
      callDuration: Duration(seconds: d.durationSeconds),
      location: "Toshkent / Soxtalashtirilgan",
      carrier: 'VoIP xizmati',
      callType: 'Kiruvchi',
      reportedCount: 187,
      riskLevel: 'danger',
      confidence: 0.95,
      warningMessage:
          "Bank kartangiz bloklangani haqida qo'ng'iroqlarga ishonmang — bankingizga to'g'ridan-to'g'ri qo'ng'iroq qiling.",
      transcription:
          "Salom, bu sizning bankingiz. Kartangiz xavfsizlik sababli bloklandi. Blokirovkani olib tashlash uchun karta raqamingizni va orqasidagi 3 xonali kodni ayting.",
      flaggedReasons: const [
        "Karta bloklanganligi haqida soxta xabar",
        "To'liq karta raqami so'rovi",
        "CVV/CVC kod so'rovi",
      ],
      keywordMatches: const [
        KeywordMatch(keyword: 'karta bloklandi', category: 'fear_tactic', weight: 0.94),
        KeywordMatch(keyword: 'karta raqami', category: 'personal_info_request', weight: 0.98),
        KeywordMatch(keyword: '3 xonali kod', category: 'security_code_request', weight: 0.97),
      ],
      voiceFeatures: const VoiceFeatures(speakingRate: 160, pitchMean: 215, stressLevel: 75),
      aiAnalysis: _bankAiAnalysis(
        voiceFindings: const ['Robot ohang elementlari', 'Sun\'iy iliqlik'],
        contentFindings: const [
          "Karta bloklanish bahonasi",
          "Karta raqami va CVV so'rovi",
        ],
        behavioralFindings: const [
          "Shoshilinch chora ko'rishga undash",
          "Tasdiqlash savollaridan qochish",
        ],
      ),
      timelineEvents: _bankTimeline(extraDangerStep: "Karta CVV so'rovi"),
      shouldWarnUser: true,
    );

ThreatDetailsModel _bankAtmPinPhish(Detection d) =>
    ThreatDetailsModel.fromDetection(
      d,
      callerName: "Noma'lum (Bank niqobi)",
      callDuration: Duration(seconds: d.durationSeconds),
      location: "Toshkent / Soxtalashtirilgan",
      carrier: 'VoIP xizmati',
      callType: 'Kiruvchi',
      reportedCount: 95,
      riskLevel: 'danger',
      confidence: 0.97,
      warningMessage:
          "Bank xodimlari ATM PIN-kodingizni HECH QACHON so'ramaydi.",
      transcription:
          "Bu bank texnik bo'limi. ATM aparatlarida xatolik aniqlandi, PIN-kodingiz qayta tekshirilishi kerak. Iltimos, 4 raqamli PIN kodingizni aytib bering.",
      flaggedReasons: const [
        "ATM PIN-kod so'rovi (mutlaq taqiq)",
        "Bank texnik bo'limi niqobi",
        "Qayta tekshirish bahonasi",
      ],
      keywordMatches: const [
        KeywordMatch(keyword: 'PIN kod', category: 'pin_code_request', weight: 0.99),
        KeywordMatch(keyword: 'ATM xatolik', category: 'fake_problem', weight: 0.85),
      ],
      voiceFeatures: const VoiceFeatures(speakingRate: 145, pitchMean: 205, stressLevel: 60),
      aiAnalysis: _bankAiAnalysis(
        voiceFindings: const ['Texnik xodim taqlidi', 'Past energetik ohang'],
        contentFindings: const [
          "ATM PIN-kod so'rovi",
          "Hech qachon qonuniy sabab bo'lmaydigan so'rov",
        ],
        behavioralFindings: const [
          "Texnik ish bahonasi",
          "Foydalanuvchi shubhasini bostirishga harakat",
        ],
      ),
      timelineEvents: _bankTimeline(extraDangerStep: "PIN-kod so'rovi"),
      shouldWarnUser: true,
    );

ThreatDetailsModel _bankInvestigation(Detection d) =>
    ThreatDetailsModel.fromDetection(
      d,
      callerName: "Noma'lum (Bank tergov niqobi)",
      callDuration: Duration(seconds: d.durationSeconds),
      location: "Toshkent / Soxtalashtirilgan",
      carrier: 'VoIP xizmati',
      callType: 'Kiruvchi',
      reportedCount: 142,
      riskLevel: 'danger',
      confidence: 0.93,
      warningMessage:
          "Bank tergovchilari mavjud emas — bunday qo'ng'iroqlar 100% firibgarlik.",
      transcription:
          "Assalomu alaykum, men bank tergov bo'limidanman. Sizning hisobingizdan shubhali pul harakatlari aniqlandi va biz uni tekshirmoqdamiz. Tergovni davom ettirish uchun internet-bank parolingizni tasdiqlang.",
      flaggedReasons: const [
        "Bank tergovchisi niqobi",
        "Internet-bank parolini so'rash",
        "Yolg'on huquqiy bosim",
        "Hokimiyat orqali manipulyatsiya",
      ],
      keywordMatches: const [
        KeywordMatch(keyword: 'tergov', category: 'authority_impersonation', weight: 0.91),
        KeywordMatch(keyword: 'parol', category: 'personal_info_request', weight: 0.97),
        KeywordMatch(keyword: 'hisob harakatlari', category: 'fear_tactic', weight: 0.80),
      ],
      voiceFeatures: const VoiceFeatures(speakingRate: 155, pitchMean: 210, stressLevel: 70),
      aiAnalysis: _bankAiAnalysis(
        voiceFindings: const ['Rasmiy, sovuq ohang', "Suhbatdoshga 'siz' bilan murojaat orqali bosim"],
        contentFindings: const [
          "Bank tergov bo'limi yo'q — soxta nom",
          "Internet-bank paroli faqat firibgarlikda so'raladi",
        ],
        behavioralFindings: const [
          "Huquqiy bosim taktikasi",
          "Hayotiy savollardan qochish",
        ],
      ),
      timelineEvents: _bankTimeline(extraDangerStep: "Internet-bank paroli so'rovi"),
      shouldWarnUser: true,
    );

ThreatDetailsModel _bankSuspiciousActivity(Detection d) =>
    ThreatDetailsModel.fromDetection(
      d,
      callerName: "Noma'lum (Bank niqobi)",
      callDuration: Duration(seconds: d.durationSeconds),
      location: "Toshkent / Soxtalashtirilgan",
      carrier: 'VoIP xizmati',
      callType: 'Kiruvchi',
      reportedCount: 73,
      riskLevel: 'danger',
      confidence: 0.90,
      warningMessage:
          "Shubhali tranzaksiya haqida bonkdan kelgan qo'ng'iroqlarni ilovangiz orqali tekshiring.",
      transcription:
          "Sizning hisobingizdan boshqa shaharda mablag' yechib olishga urinish bo'ldi. Tranzaksiyani bloklash uchun shaxsiy ma'lumotlaringizni tasdiqlang.",
      flaggedReasons: const [
        "Shubhali tranzaksiya bahonasi",
        "Shaxsiy ma'lumot tasdiqlash so'rovi",
        "Boshqa shahar manipulyatsiyasi",
      ],
      keywordMatches: const [
        KeywordMatch(keyword: 'shubhali tranzaksiya', category: 'fear_tactic', weight: 0.88),
        KeywordMatch(keyword: 'shaxsiy ma\'lumot', category: 'personal_info_request', weight: 0.92),
      ],
      voiceFeatures: const VoiceFeatures(speakingRate: 165, pitchMean: 225, stressLevel: 72),
      aiAnalysis: _bankAiAnalysis(
        voiceFindings: const ['Operator taqlidi', "O'ylab javob berish vaqtini cheklash"],
        contentFindings: const [
          "Sun'iy 'boshqa shahar' bahonasi",
          "Shaxsiy ma'lumotlarni og'zaki tasdiqlash so'rovi",
        ],
        behavioralFindings: const ['Daqiqalar ichida bosim', 'Tahdidsiz ammo qat\'iy ohang'],
      ),
      timelineEvents: _bankTimeline(),
      shouldWarnUser: true,
    );

ThreatDetailsModel _bankFakeAppLink(Detection d) =>
    ThreatDetailsModel.fromDetection(
      d,
      callerName: "Noma'lum (Bank niqobi)",
      callDuration: Duration(seconds: d.durationSeconds),
      location: "Toshkent / Soxtalashtirilgan",
      carrier: 'VoIP xizmati',
      callType: 'Kiruvchi',
      reportedCount: 124,
      riskLevel: 'danger',
      confidence: 0.91,
      warningMessage:
          "Bankning rasmiy ilovasini faqat App Store / Google Play orqali yangilang — qo'ng'iroqda kelgan havolaga BOSMANG.",
      transcription:
          "Mobil ilovamiz yangilandi. Eskirgan versiyani yangilamasangiz, hisobingizga kira olmaysiz. Hozirgina yuborgan SMS havolasini ochib, ilovani o'rnating.",
      flaggedReasons: const [
        "SMS orqali shubhali APK havolasi",
        "Rasmiy do'kondan tashqari o'rnatish",
        "Tahdid bilan ilova yangilash",
      ],
      keywordMatches: const [
        KeywordMatch(keyword: 'ilova yangilash', category: 'apk_install_lure', weight: 0.86),
        KeywordMatch(keyword: 'havola', category: 'phishing_link', weight: 0.88),
        KeywordMatch(keyword: 'kira olmaysiz', category: 'fear_tactic', weight: 0.75),
      ],
      voiceFeatures: const VoiceFeatures(speakingRate: 158, pitchMean: 210, stressLevel: 65),
      aiAnalysis: _bankAiAnalysis(
        voiceFindings: const ['Texnik xodim taqlidi', "Yuqori 'foydalilik' ohangida"],
        contentFindings: const [
          "Bank ilovasi faqat rasmiy do'kondan yangilanadi",
          "SMS havolasiga troyan APK biriktirilgan bo'lishi mumkin",
        ],
        behavioralFindings: const [
          "Texnik majburlash orqali APK o'rnatish",
          "Foydalanuvchidan ehtiyotsizlikni talab qilish",
        ],
      ),
      timelineEvents: _bankTimeline(extraDangerStep: "Shubhali APK havolasi yuborildi"),
      shouldWarnUser: true,
    );

ThreatDetailsModel _bankLoanCommission(Detection d) =>
    ThreatDetailsModel.fromDetection(
      d,
      callerName: "Noma'lum (Kredit bo'limi niqobi)",
      callDuration: Duration(seconds: d.durationSeconds),
      location: "Toshkent / Soxtalashtirilgan",
      carrier: 'VoIP xizmati',
      callType: 'Kiruvchi',
      reportedCount: 56,
      riskLevel: 'danger',
      confidence: 0.84,
      warningMessage:
          "Haqiqiy kredit byurosi pulni OLDINDAN ushlamaydi — bu klassik 'advance fee' firibgarligi.",
      transcription:
          "Tabriklayman, sizning kredit so'rovingiz tasdiqlandi! Lekin sug'urta komissiyasi 500.000 so'm. Pulni o'tkazsangiz, ertaga 50 mln so'm hisobingizda bo'ladi.",
      flaggedReasons: const [
        "Oldindan komissiya talab qilinishi",
        "Tasdiqlanmagan kredit takliflari",
        "Tezda pul jo'natish bosimi",
      ],
      keywordMatches: const [
        KeywordMatch(keyword: 'sug\'urta komissiyasi', category: 'advance_fee_fraud', weight: 0.93),
        KeywordMatch(keyword: 'kredit tasdiqlandi', category: 'too_good_to_be_true', weight: 0.78),
      ],
      voiceFeatures: const VoiceFeatures(speakingRate: 180, pitchMean: 240, stressLevel: 55),
      aiAnalysis: _bankAiAnalysis(
        voiceFindings: const ['Haddan tashqari hayajonli ohang', 'Iqtisodiy chiroyli taklif'],
        contentFindings: const [
          "Oldindan komissiya — klassik aldash",
          "Ariza topshirmagan kredit tasdiqlanishi mumkin emas",
        ],
        behavioralFindings: const ["Hayajonlanishni ko'paytirish", 'Tanqidiy fikrlashga to\'sqinlik'],
      ),
      timelineEvents: _bankTimeline(),
      shouldWarnUser: true,
    );

ThreatDetailsModel _bankTransferConfirm(Detection d) =>
    ThreatDetailsModel.fromDetection(
      d,
      callerName: "Noma'lum",
      callDuration: Duration(seconds: d.durationSeconds),
      location: "Toshkent / Soxtalashtirilgan",
      carrier: 'VoIP xizmati',
      callType: 'Kiruvchi',
      reportedCount: 41,
      riskLevel: 'danger',
      confidence: 0.86,
      warningMessage:
          "O'zingiz boshlamagan pul o'tkazma tasdiqlash kodlarini HECH KIMGA aytmang.",
      transcription:
          "Sizning kartangizga pul o'tkazma keldi. Mablag'ni qabul qilish uchun bizga telefoningizga kelgan tasdiqlash kodini bering.",
      flaggedReasons: const [
        "Boshlanmagan pul o'tkazma bahonasi",
        "Tasdiqlash kodi so'rovi",
      ],
      keywordMatches: const [
        KeywordMatch(keyword: 'tasdiqlash kodi', category: 'security_code_request', weight: 0.96),
        KeywordMatch(keyword: "pul o'tkazma", category: 'banking_pretext', weight: 0.78),
      ],
      voiceFeatures: const VoiceFeatures(speakingRate: 162, pitchMean: 218, stressLevel: 60),
      aiAnalysis: _bankAiAnalysis(
        voiceFindings: const ['Yumshoq, do\'stona ohang', "Murojaat 'yordam berish' niyatida"],
        contentFindings: const [
          "Pul o'tkazmani qabul qilish uchun kod kerak emas — bu yolg'on",
          "Aslida bu kod sizning hisobingizdan pul yechish uchun",
        ],
        behavioralFindings: const [
          "Foydalanuvchini 'foyda olayotgan' deb ishontirish",
          "Texnik bilimsizlikdan foydalanish",
        ],
      ),
      timelineEvents: _bankTimeline(),
      shouldWarnUser: true,
    );

ThreatDetailsModel _bankCreditOffer(Detection d) =>
    ThreatDetailsModel.fromDetection(
      d,
      callerName: "Noma'lum (Marketing niqobi)",
      callDuration: Duration(seconds: d.durationSeconds),
      location: "Toshkent / Soxtalashtirilgan",
      carrier: 'VoIP xizmati',
      callType: 'Kiruvchi',
      reportedCount: 32,
      riskLevel: 'suspicious',
      confidence: 0.74,
      warningMessage:
          "Shaxsiy ma'lumotlaringizni telefon orqali bermang — bank dasturlarida ariza topshiring.",
      transcription:
          "Salom! Sizga eksklyuziv premium kredit karta taklif etamiz. Ariza topshirish uchun pasport seriyangiz va STIRingizni ayting.",
      flaggedReasons: const [
        "Shaxsiy ma'lumot telefon orqali so'rovi",
        "So'ralmagan kredit karta taklifi",
      ],
      keywordMatches: const [
        KeywordMatch(keyword: 'pasport seriyasi', category: 'personal_info_request', weight: 0.85),
        KeywordMatch(keyword: 'eksklyuziv taklif', category: 'too_good_to_be_true', weight: 0.62),
      ],
      voiceFeatures: const VoiceFeatures(speakingRate: 170, pitchMean: 235, stressLevel: 45),
      aiAnalysis: _bankAiAnalysis(
        voiceFindings: const ['Marketing operatori ohangi', 'Iliq, do\'stona uslub'],
        contentFindings: const [
          "Pasport va STIR ma'lumotlari telefon orqali olinmasligi kerak",
          "Bank takliflari rasmiy kanal orqali keladi",
        ],
        behavioralFindings: const ["Foydaning hashamati orqali ehtiyotsizlikka undash"],
      ),
      timelineEvents: _suspiciousTimeline(),
      shouldWarnUser: true,
    );

// ---------------------------------------------------------------------------
// Non-banking fraud builders ------------------------------------------------
// ---------------------------------------------------------------------------

ThreatDetailsModel _taxImpersonation(Detection d) =>
    ThreatDetailsModel.fromDetection(
      d,
      callerName: "Noma'lum (Soliq inspektor niqobi)",
      callDuration: Duration(seconds: d.durationSeconds),
      location: "Toshkent / Soxtalashtirilgan",
      carrier: 'VoIP xizmati',
      callType: 'Kiruvchi',
      reportedCount: 87,
      riskLevel: 'danger',
      confidence: 0.89,
      warningMessage:
          "Soliq xodimlari telefon orqali to'lov yoki shaxsiy ma'lumot so'ramaydi.",
      transcription:
          "Bu Soliq inspeksiyasidan. Sizda 4.200.000 so'm soliq qarz bor. Bugun to'lamasangiz, ish ochiladi va hisoblaringiz bloklanadi.",
      flaggedReasons: const [
        "Soliq xodimi imitatsiyasi",
        "Qarz va sud tahdidi",
        "Telefon orqali to'lov talabi",
      ],
      keywordMatches: const [
        KeywordMatch(keyword: 'soliq qarz', category: 'authority_impersonation', weight: 0.90),
        KeywordMatch(keyword: 'sud bloklanish', category: 'legal_threat', weight: 0.86),
      ],
      voiceFeatures: const VoiceFeatures(speakingRate: 170, pitchMean: 225, stressLevel: 80),
      aiAnalysis: _bankAiAnalysis(
        voiceFindings: const ['Rasmiy ohang', 'Tahdid orqali bosim'],
        contentFindings: const [
          "Hukumat xodimi telefon orqali to'lov so'ramaydi",
          "Sud orqali tahdid — manipulyatsiya taktikasi",
        ],
        behavioralFindings: const ['Daqiqalar ichida qaror qabul qilishga undash'],
      ),
      timelineEvents: _bankTimeline(),
      shouldWarnUser: true,
    );

ThreatDetailsModel _lotteryScam(Detection d) =>
    ThreatDetailsModel.fromDetection(
      d,
      callerName: "Noma'lum (Sovrin bildirishnomasi)",
      callDuration: Duration(seconds: d.durationSeconds),
      location: "Noma'lum / Soxtalashtirilgan",
      carrier: 'VoIP xizmati',
      callType: 'Kiruvchi',
      reportedCount: 28,
      riskLevel: 'suspicious',
      confidence: 0.73,
      warningMessage:
          "Yutuq olish uchun avval to'lov so'ralsa — 100% firibgarlik.",
      transcription:
          "Tabriklaymiz! Siz Coca-Cola lotereyasida iPhone 17 Pro yutdingiz! Sovrinni olish uchun 250.000 so'm yetkazib berish to'lovini bering.",
      flaggedReasons: const [
        "Ishtirok etmagan lotereya 'g'olibligi'",
        "Yutuq olish uchun oldindan to'lov so'rovi",
      ],
      keywordMatches: const [
        KeywordMatch(keyword: 'yutdingiz', category: 'lottery_scam', weight: 0.85),
        KeywordMatch(keyword: 'yetkazib berish to\'lovi', category: 'advance_fee_fraud', weight: 0.92),
      ],
      voiceFeatures: const VoiceFeatures(speakingRate: 190, pitchMean: 245, stressLevel: 55),
      aiAnalysis: _bankAiAnalysis(
        voiceFindings: const ['Haddan tashqari hayajonli, baland ohang'],
        contentFindings: const ['Coca-Cola bunday lotereya o\'tkazmaydi', 'Sovrindan oldin to\'lov — klassik aldash'],
        behavioralFindings: const ['Hayajon orqali shubhani bostirish'],
      ),
      timelineEvents: _suspiciousTimeline(),
      shouldWarnUser: true,
    );

ThreatDetailsModel _techSupportScam(Detection d) =>
    ThreatDetailsModel.fromDetection(
      d,
      callerName: 'Microsoft Yordam (soxta)',
      callDuration: Duration(seconds: d.durationSeconds),
      location: "Noma'lum / Soxtalashtirilgan",
      carrier: 'VoIP xizmati',
      callType: 'Kiruvchi',
      reportedCount: 64,
      riskLevel: 'suspicious',
      confidence: 0.78,
      warningMessage:
          "Microsoft / Google hech qachon foydalanuvchilarga to'g'ridan-to'g'ri qo'ng'iroq qilmaydi.",
      transcription:
          "Hello, this is Microsoft Technical Support. We detected a serious virus on your device. We need remote access to fix it immediately — \$299 service fee.",
      flaggedReasons: const [
        'Microsoft xodimi niqobi',
        "Masofaviy kirish so'rovi",
        "Dollarli to'lov talabi",
      ],
      keywordMatches: const [
        KeywordMatch(keyword: 'remote access', category: 'remote_control_request', weight: 0.92),
        KeywordMatch(keyword: 'Microsoft', category: 'tech_support_scam', weight: 0.85),
      ],
      voiceFeatures: const VoiceFeatures(speakingRate: 175, pitchMean: 220, stressLevel: 65),
      aiAnalysis: _bankAiAnalysis(
        voiceFindings: const ["Da'vo qilingan brendga mos kelmaydigan aksent"],
        contentFindings: const ["Remote-desktop firibgarligi", "USD to'lov talab qilinishi — Yevro/dollar firibgarliklarining belgisi"],
        behavioralFindings: const ['Texnik bilimsizlikdan foydalanish'],
      ),
      timelineEvents: _suspiciousTimeline(),
      shouldWarnUser: true,
    );

ThreatDetailsModel _subscriptionTrap(Detection d) =>
    ThreatDetailsModel.fromDetection(
      d,
      callerName: "Noma'lum",
      callDuration: Duration(seconds: d.durationSeconds),
      location: "Noma'lum",
      carrier: 'VoIP xizmati',
      callType: 'Kiruvchi',
      reportedCount: 14,
      riskLevel: 'suspicious',
      confidence: 0.62,
      warningMessage:
          "Tan olmagan obunalaringiz haqida xabarda darhol karta bermang — istalgan vaqtda rasmiy ilova orqali tekshiring.",
      transcription:
          "Sizning obunangiz avtomatik ravishda 1 yilga uzaytirildi. Bekor qilish uchun karta ma'lumotlaringizni tasdiqlashingiz kerak.",
      flaggedReasons: const [
        "Tan olinmagan 'obuna' bahonasi",
        "Karta ma'lumotlarini telefon orqali so'rash",
      ],
      keywordMatches: const [
        KeywordMatch(keyword: 'obuna uzaytirildi', category: 'subscription_pretext', weight: 0.66),
        KeywordMatch(keyword: 'karta ma\'lumotlari', category: 'personal_info_request', weight: 0.78),
      ],
      voiceFeatures: const VoiceFeatures(speakingRate: 155, pitchMean: 210, stressLevel: 40),
      aiAnalysis: _bankAiAnalysis(
        voiceFindings: const ['Operator ohangi', 'Iliq, do\'stona'],
        contentFindings: const ["Tan olinmagan obuna bahonasi tipik to'lov-aldash sxemasi"],
        behavioralFindings: const ["Pul yo'qotmaslik istagidan foydalanish"],
      ),
      timelineEvents: _suspiciousTimeline(),
      shouldWarnUser: true,
    );

// ---------------------------------------------------------------------------
// Safe call builders -------------------------------------------------------
// ---------------------------------------------------------------------------

ThreatDetailsModel _safeFamily(Detection d) =>
    ThreatDetailsModel.fromDetection(
      d,
      callerName: 'Onam',
      callDuration: Duration(seconds: d.durationSeconds),
      location: "Toshkent, O'zbekiston",
      carrier: 'Uzmobile',
      callType: 'Kiruvchi',
      reportedCount: 0,
      riskLevel: 'safe',
      confidence: 0.96,
      warningMessage: '',
      transcription:
          "Salom, bugun kelyapsanmi? Osh tayyorladim. Akangga ham aytdim, soat 7da uchrashamiz.",
      flaggedReasons: const [],
      keywordMatches: const [],
      voiceFeatures: const VoiceFeatures(speakingRate: 135, pitchMean: 195, stressLevel: 18),
      aiAnalysis: AIAnalysis(
        voiceAnalysis: VoiceAnalysis(confidence: 0.94, findings: const [
          'Tabiiy nutq naqshlari',
          'Oilaviy iliq ohang',
          'Oddiy fon shovqini (uyda)',
        ]),
        contentAnalysis: ContentAnalysis(confidence: 0.97, findings: const [
          'Oddiy oilaviy suhbat',
          'Hech qanday shubhali kalit so\'z aniqlanmadi',
        ]),
        behavioralPatterns: BehavioralPatterns(confidence: 0.95, patterns: const [
          'Oddiy suhbat oqimi',
          'Bosim taktikasi yo\'q',
        ]),
      ),
      timelineEvents: [
        TimelineEvent(event: "Qo'ng'iroq boshlandi", timestamp: const Duration(seconds: 0), type: EventType.success),
        TimelineEvent(event: "Kontaktlardan tanildi: Onam", timestamp: const Duration(seconds: 1), type: EventType.success),
        TimelineEvent(event: 'Oddiy suhbat oqimi', timestamp: const Duration(seconds: 8), type: EventType.success),
        TimelineEvent(event: "Qo'ng'iroq tugadi", timestamp: Duration(seconds: d.durationSeconds), type: EventType.success),
      ],
      shouldWarnUser: false,
    );

ThreatDetailsModel _safeColleague(Detection d) =>
    ThreatDetailsModel.fromDetection(
      d,
      callerName: 'Akmal (ish)',
      callDuration: Duration(seconds: d.durationSeconds),
      location: "Toshkent, O'zbekiston",
      carrier: 'Beeline',
      callType: 'Chiquvchi',
      reportedCount: 0,
      riskLevel: 'safe',
      confidence: 0.93,
      warningMessage: '',
      transcription:
          "Akmal, ertaga uchrashuvga 10 daqiqa kech kelaman, yo'lda probka. Sen oldindan boshla iltimos.",
      flaggedReasons: const [],
      keywordMatches: const [],
      voiceFeatures: const VoiceFeatures(speakingRate: 150, pitchMean: 178, stressLevel: 22),
      aiAnalysis: AIAnalysis(
        voiceAnalysis: VoiceAnalysis(confidence: 0.90, findings: const ['Tabiiy nutq, ish ohangi']),
        contentAnalysis: ContentAnalysis(confidence: 0.93, findings: const ['Ish bo\'yicha muvofiqlashtirish']),
        behavioralPatterns: BehavioralPatterns(confidence: 0.90, patterns: const ['Hech qanday shubhali namuna']),
      ),
      timelineEvents: [
        TimelineEvent(event: "Qo'ng'iroq boshlandi", timestamp: const Duration(seconds: 0), type: EventType.success),
        TimelineEvent(event: 'Kontaktlardan tanildi: Akmal (ish)', timestamp: const Duration(seconds: 1), type: EventType.success),
        TimelineEvent(event: 'Qisqa muvofiqlashtirish', timestamp: const Duration(seconds: 5), type: EventType.success),
        TimelineEvent(event: "Qo'ng'iroq tugadi", timestamp: Duration(seconds: d.durationSeconds), type: EventType.success),
      ],
      shouldWarnUser: false,
    );

// ---------------------------------------------------------------------------
// Shared helpers -----------------------------------------------------------
// ---------------------------------------------------------------------------

AIAnalysis _bankAiAnalysis({
  required List<String> voiceFindings,
  required List<String> contentFindings,
  required List<String> behavioralFindings,
}) {
  return AIAnalysis(
    voiceAnalysis: VoiceAnalysis(confidence: 0.88, findings: voiceFindings),
    contentAnalysis: ContentAnalysis(confidence: 0.92, findings: contentFindings),
    behavioralPatterns: BehavioralPatterns(confidence: 0.86, patterns: behavioralFindings),
  );
}

List<TimelineEvent> _bankTimeline({String? extraDangerStep}) => [
      TimelineEvent(event: "Qo'ng'iroq boshlandi", timestamp: const Duration(seconds: 0), type: EventType.info),
      TimelineEvent(event: 'Bank xodimi sifatida tanishtirish', timestamp: const Duration(seconds: 4), type: EventType.warning),
      TimelineEvent(event: 'Shoshilinch bahona aniqlandi', timestamp: const Duration(seconds: 12), type: EventType.warning),
      if (extraDangerStep != null)
        TimelineEvent(event: extraDangerStep, timestamp: const Duration(seconds: 22), type: EventType.danger),
      TimelineEvent(event: 'Firibgarlik naqshi tasdiqlandi', timestamp: const Duration(seconds: 35), type: EventType.danger),
      TimelineEvent(event: "Qo'ng'iroq tugadi — foydalanuvchi ogohlantirildi", timestamp: const Duration(seconds: 80), type: EventType.danger),
    ];

List<TimelineEvent> _suspiciousTimeline() => [
      TimelineEvent(event: "Qo'ng'iroq boshlandi", timestamp: const Duration(seconds: 0), type: EventType.info),
      TimelineEvent(event: "Qo'ng'iroqchi ID tahlili yakunlandi", timestamp: const Duration(seconds: 4), type: EventType.warning),
      TimelineEvent(event: "Shubhali iboralar aniqlandi", timestamp: const Duration(seconds: 18), type: EventType.warning),
      TimelineEvent(event: "Qo'ng'iroq tugadi", timestamp: const Duration(seconds: 110), type: EventType.warning),
    ];
