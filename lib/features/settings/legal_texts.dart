/// Readora legal content (Privacy Policy, Terms of Use, About), English + Bangla.
///
/// BEFORE YOU PUBLISH: change [kSupportEmail] to your real address and have the
/// texts reviewed to match how your app really works (ideally by a lawyer).

const String kAppVersion = '1.0.0';
const String kSupportEmail = 'support@readora.app';

class LegalSection {
  final String title;
  final List<String> paragraphs;
  final List<String> bullets;
  const LegalSection(this.title, {this.paragraphs = const [], this.bullets = const []});
}

class LegalDoc {
  final String lastUpdated;
  final String intro;
  final List<LegalSection> sections;
  const LegalDoc({required this.lastUpdated, required this.intro, required this.sections});
}

/// kind: 'privacy' | 'terms'
LegalDoc legalDoc(String kind, bool bn) {
  if (kind == 'terms') return bn ? _termsBn : _termsEn;
  return bn ? _privacyBn : _privacyEn;
}

/// About screen texts.
class AboutTexts {
  final String tagline, story, storyTitle, featuresTitle, commitTitle, commit;
  final List<List<String>> features; // [title, description]
  const AboutTexts({
    required this.tagline,
    required this.storyTitle,
    required this.story,
    required this.featuresTitle,
    required this.features,
    required this.commitTitle,
    required this.commit,
  });
}

AboutTexts aboutTexts(bool bn) => bn ? _aboutBn : _aboutEn;

const AboutTexts _aboutEn = AboutTexts(
  tagline: 'Discover your next favorite story.',
  storyTitle: 'Our Story',
  story:
      'Readora is a reading app for books in Bangla and English. We bring a growing library together '
      'with a clean, distraction-free reader so you can find, collect and enjoy your next read anywhere, anytime.',
  featuresTitle: 'What you can do',
  features: [
    ['Discover', 'Explore books by category and search the whole library.'],
    ['Read comfortably', 'Choose text size, serif or sans, and Light, Dark or Sepia mode.'],
    ['Pick up where you stopped', 'Your page, bookmarks and highlights are saved for you.'],
    ['Free and Premium', 'Read free books right away, and subscribe to unlock Premium books.'],
    ['Build a habit', 'Set a daily reading goal and keep your reading streak going.'],
    ['Bangla and English', 'Use the whole app in your language.'],
  ],
  commitTitle: 'Our commitment',
  commit:
      'We aim for a calm, ad-free reading experience, respect for your privacy, and steady improvement '
      'based on what our readers tell us.',
);

const AboutTexts _aboutBn = AboutTexts(
  tagline: 'আপনার পরের প্রিয় গল্পটি খুঁজে নিন।',
  storyTitle: 'আমাদের কথা',
  story:
      'Readora বাংলা ও ইংরেজি বই পড়ার একটি অ্যাপ। বাড়তে থাকা বইয়ের সংগ্রহ আর ঝামেলাহীন পড়ার অভিজ্ঞতা এক জায়গায় এনেছি, '
      'যাতে আপনি যেকোনো সময়, যেকোনো জায়গায় পরের বইটি খুঁজে পড়তে পারেন।',
  featuresTitle: 'যা যা করতে পারবেন',
  features: [
    ['খুঁজে নিন', 'ক্যাটাগরি অনুযায়ী বই দেখুন এবং পুরো সংগ্রহে সার্চ করুন।'],
    ['আরামে পড়ুন', 'লেখার আকার, সেরিফ বা স্যান্স ফন্ট এবং লাইট, ডার্ক বা সেপিয়া মোড বেছে নিন।'],
    ['যেখানে থেমেছিলেন সেখান থেকে', 'আপনার পৃষ্ঠা, বুকমার্ক ও হাইলাইট সংরক্ষিত থাকে।'],
    ['ফ্রি ও প্রিমিয়াম', 'ফ্রি বই সাথে সাথে পড়ুন, আর সাবস্ক্রাইব করে প্রিমিয়াম বই খুলুন।'],
    ['অভ্যাস গড়ুন', 'প্রতিদিনের পড়ার লক্ষ্য ঠিক করুন এবং ধারাবাহিকতা ধরে রাখুন।'],
    ['বাংলা ও ইংরেজি', 'পুরো অ্যাপ নিজের ভাষায় ব্যবহার করুন।'],
  ],
  commitTitle: 'আমাদের অঙ্গীকার',
  commit:
      'আমরা চাই শান্ত, বিজ্ঞাপনমুক্ত পড়ার অভিজ্ঞতা, আপনার গোপনীয়তার প্রতি সম্মান এবং পাঠকদের মতামত অনুযায়ী ধারাবাহিক উন্নতি।',
);

// ---------------------------------------------------------------- Privacy
const LegalDoc _privacyEn = LegalDoc(
  lastUpdated: 'November 2026',
  intro:
      'Your privacy matters to us. This Privacy Policy explains what information Readora collects, '
      'how we use it, and the choices you have. By using Readora you agree to the practices described here.',
  sections: [
    LegalSection(
      'Information we collect',
      paragraphs: ['We collect only what we need to run Readora and improve your reading experience.'],
      bullets: [
        'Account: your name and email address when you sign up, or the basic profile details from your Google account if you choose Google sign-in.',
        'Reading data: the books you open, your current page, bookmarks, highlights, wishlist, ratings and reviews.',
        'Goals and streaks: your daily reading goal and the days you read.',
        'Subscription: your plan and its expiry date. Payments are handled by the payment provider; we do not store your card details or mobile-wallet PIN.',
        'Preferences: language, theme and reader settings.',
        'Basic technical data, such as device type and error information, to keep the app working.',
      ],
    ),
    LegalSection(
      'How we use your information',
      bullets: [
        'To create your account and keep you signed in.',
        'To save your library and let you continue reading where you stopped.',
        'To unlock Premium books and manage your subscription.',
        'To show your reading goal and streak.',
        'To keep the app secure, fix problems and improve it.',
        'To meet legal obligations.',
      ],
    ),
    LegalSection(
      'Services we use',
      paragraphs: ['Readora relies on trusted third-party services to work. They process data only as needed to provide their service.'],
      bullets: [
        'Supabase: secure sign-in and storage of your account and reading data.',
        'Google: optional Google sign-in, and Google Fonts to display text.',
        'Project Gutenberg and other sources: public-domain books and covers are loaded from the internet.',
        'Translation service: if you use the English-to-Bangla translate feature, the text you choose to translate is sent to a translation provider.',
        'Payment providers: used to process subscription payments once enabled.',
      ],
    ),
    LegalSection(
      'Data stored on your device',
      paragraphs: [
        'Settings, reading progress and downloaded books may be stored on your phone so Readora works smoothly. '
            'Uninstalling the app removes this local data.',
      ],
    ),
    LegalSection(
      'Sharing of information',
      paragraphs: ['We do not sell your personal data. We share it only:'],
      bullets: [
        'With the service providers listed above, to run the app.',
        'When the law or a valid legal request requires it.',
        'To protect the rights, safety and security of Readora and its users.',
      ],
    ),
    LegalSection(
      'Data security',
      paragraphs: [
        'We use reasonable safeguards, including encrypted connections and access rules on our database, to protect your data. '
            'No system is completely secure, so please use a strong, unique password.',
      ],
    ),
    LegalSection(
      'Retention and deletion',
      paragraphs: [
        'We keep your data while your account is active. You can delete your account and reading data at any time from '
            'Profile > Delete account. After deletion we remove or anonymise your personal data, unless the law requires us to keep it.',
      ],
    ),
    LegalSection(
      'Your choices and rights',
      bullets: [
        'See and update your profile information.',
        'Delete your account and data from within the app.',
        'Change language, theme and reading settings at any time.',
        'Contact us with any privacy question or request.',
      ],
    ),
    LegalSection(
      "Children's privacy",
      paragraphs: [
        'Readora is not directed at children under 13 and we do not knowingly collect their personal data. '
            'If you believe a child has given us data, contact us and we will delete it.',
      ],
    ),
    LegalSection(
      'Changes to this policy',
      paragraphs: [
        'We may update this policy from time to time. When we do, we will change the "Last updated" date and, for important changes, tell you in the app.',
      ],
    ),
    LegalSection(
      'Contact us',
      paragraphs: ['Questions about this policy? Email us at $kSupportEmail.'],
    ),
  ],
);

const LegalDoc _privacyBn = LegalDoc(
  lastUpdated: 'নভেম্বর ২০২৬',
  intro:
      'আপনার গোপনীয়তা আমাদের কাছে গুরুত্বপূর্ণ। এই নীতিতে বলা হয়েছে Readora কী তথ্য সংগ্রহ করে, কীভাবে ব্যবহার করে এবং আপনার কী কী বিকল্প আছে। '
      'Readora ব্যবহার করলে আপনি এখানে বর্ণিত নিয়মগুলো মেনে নিচ্ছেন।',
  sections: [
    LegalSection(
      'আমরা কী তথ্য সংগ্রহ করি',
      paragraphs: ['Readora চালাতে ও আপনার পড়ার অভিজ্ঞতা ভালো করতে যতটুকু দরকার, শুধু ততটুকুই সংগ্রহ করি।'],
      bullets: [
        'অ্যাকাউন্ট: সাইন আপের সময় আপনার নাম ও ইমেইল, অথবা গুগল সাইন-ইন বেছে নিলে আপনার গুগল অ্যাকাউন্টের প্রাথমিক প্রোফাইল তথ্য।',
        'পড়ার তথ্য: আপনি যে বই খোলেন, বর্তমান পৃষ্ঠা, বুকমার্ক, হাইলাইট, উইশলিস্ট, রেটিং ও রিভিউ।',
        'লক্ষ্য ও ধারাবাহিকতা: প্রতিদিনের পড়ার লক্ষ্য এবং যেসব দিন আপনি পড়েছেন।',
        'সাবস্ক্রিপশন: আপনার প্ল্যান ও মেয়াদ। পেমেন্ট পেমেন্ট প্রদানকারী সংস্থা সামলায়; আমরা আপনার কার্ডের তথ্য বা মোবাইল ওয়ালেটের পিন সংরক্ষণ করি না।',
        'পছন্দ: ভাষা, থিম ও রিডারের সেটিংস।',
        'অ্যাপ সচল রাখতে প্রাথমিক প্রযুক্তিগত তথ্য, যেমন ডিভাইসের ধরন ও ত্রুটির তথ্য।',
      ],
    ),
    LegalSection(
      'আমরা কীভাবে ব্যবহার করি',
      bullets: [
        'আপনার অ্যাকাউন্ট তৈরি করতে ও লগইন রাখতে।',
        'আপনার লাইব্রেরি সংরক্ষণ করতে এবং যেখানে থেমেছিলেন সেখান থেকে আবার পড়তে দিতে।',
        'প্রিমিয়াম বই খুলতে ও সাবস্ক্রিপশন সামলাতে।',
        'আপনার পড়ার লক্ষ্য ও ধারাবাহিকতা দেখাতে।',
        'অ্যাপ নিরাপদ রাখতে, সমস্যা ঠিক করতে ও উন্নত করতে।',
        'আইনি বাধ্যবাধকতা পূরণ করতে।',
      ],
    ),
    LegalSection(
      'যেসব সেবা আমরা ব্যবহার করি',
      paragraphs: ['Readora চালাতে কিছু বিশ্বস্ত তৃতীয় পক্ষের সেবা ব্যবহার হয়। তারা শুধু নিজেদের সেবা দেওয়ার জন্য যতটুকু দরকার ততটুকু তথ্য প্রক্রিয়া করে।'],
      bullets: [
        'Supabase: নিরাপদ লগইন এবং আপনার অ্যাকাউন্ট ও পড়ার তথ্য সংরক্ষণ।',
        'Google: ঐচ্ছিক গুগল সাইন-ইন এবং লেখা দেখাতে Google Fonts।',
        'Project Gutenberg ও অন্যান্য উৎস: পাবলিক ডোমেইন বই ও কভার ইন্টারনেট থেকে আনা হয়।',
        'অনুবাদ সেবা: ইংরেজি থেকে বাংলা অনুবাদ সুবিধা ব্যবহার করলে আপনার বেছে নেওয়া লেখা একটি অনুবাদ সেবাদাতার কাছে পাঠানো হয়।',
        'পেমেন্ট প্রদানকারী: সাবস্ক্রিপশনের পেমেন্ট চালু হলে তা প্রক্রিয়া করতে।',
      ],
    ),
    LegalSection(
      'আপনার ফোনে রাখা তথ্য',
      paragraphs: [
        'Readora যাতে সহজে চলে সেজন্য সেটিংস, পড়ার অগ্রগতি ও ডাউনলোড করা বই আপনার ফোনে জমা থাকতে পারে। অ্যাপ আনইনস্টল করলে এই তথ্য মুছে যায়।',
      ],
    ),
    LegalSection(
      'তথ্য শেয়ার',
      paragraphs: ['আমরা আপনার ব্যক্তিগত তথ্য বিক্রি করি না। শুধু এই ক্ষেত্রে শেয়ার করি:'],
      bullets: [
        'অ্যাপ চালাতে উপরে উল্লেখ করা সেবাদাতাদের সাথে।',
        'আইন বা বৈধ আইনি অনুরোধে প্রয়োজন হলে।',
        'Readora ও এর ব্যবহারকারীদের অধিকার, নিরাপত্তা ও সুরক্ষার জন্য।',
      ],
    ),
    LegalSection(
      'তথ্যের নিরাপত্তা',
      paragraphs: [
        'আপনার তথ্য রক্ষায় আমরা যুক্তিসঙ্গত ব্যবস্থা নিই, যেমন এনক্রিপ্টেড সংযোগ ও ডেটাবেসে অ্যাক্সেস নিয়ম। কোনো ব্যবস্থাই শতভাগ নিরাপদ নয়, তাই শক্তিশালী ও আলাদা পাসওয়ার্ড ব্যবহার করুন।',
      ],
    ),
    LegalSection(
      'তথ্য রাখা ও মুছে ফেলা',
      paragraphs: [
        'আপনার অ্যাকাউন্ট সচল থাকা পর্যন্ত আমরা তথ্য রাখি। প্রোফাইল > অ্যাকাউন্ট মুছুন থেকে যেকোনো সময় আপনি অ্যাকাউন্ট ও পড়ার তথ্য মুছতে পারবেন। '
            'মুছে ফেলার পর আইনে রাখা বাধ্যতামূলক না হলে আমরা আপনার ব্যক্তিগত তথ্য মুছে ফেলি বা পরিচয়হীন করি।',
      ],
    ),
    LegalSection(
      'আপনার বিকল্প ও অধিকার',
      bullets: [
        'নিজের প্রোফাইলের তথ্য দেখা ও হালনাগাদ করা।',
        'অ্যাপের ভেতর থেকেই অ্যাকাউন্ট ও তথ্য মুছে ফেলা।',
        'যেকোনো সময় ভাষা, থিম ও পড়ার সেটিংস বদলানো।',
        'গোপনীয়তা নিয়ে যেকোনো প্রশ্ন বা অনুরোধে আমাদের জানানো।',
      ],
    ),
    LegalSection(
      'শিশুদের গোপনীয়তা',
      paragraphs: [
        'Readora ১৩ বছরের কম বয়সী শিশুদের জন্য নয় এবং আমরা জেনেশুনে তাদের তথ্য সংগ্রহ করি না। কোনো শিশু আমাদের তথ্য দিয়েছে মনে হলে আমাদের জানান, আমরা তা মুছে ফেলব।',
      ],
    ),
    LegalSection(
      'নীতির পরিবর্তন',
      paragraphs: [
        'আমরা সময়ে সময়ে এই নীতি হালনাগাদ করতে পারি। তখন "সর্বশেষ হালনাগাদ" তারিখ বদলাব এবং গুরুত্বপূর্ণ পরিবর্তন হলে অ্যাপে জানাব।',
      ],
    ),
    LegalSection(
      'যোগাযোগ',
      paragraphs: ['এই নীতি নিয়ে প্রশ্ন থাকলে ইমেইল করুন: $kSupportEmail'],
    ),
  ],
);

// ---------------------------------------------------------------- Terms
const LegalDoc _termsEn = LegalDoc(
  lastUpdated: 'November 2026',
  intro:
      'Welcome to Readora. These Terms of Use apply when you use the Readora app. '
      'By creating an account or using the app, you agree to these Terms. If you do not agree, please do not use Readora.',
  sections: [
    LegalSection(
      'Eligibility',
      paragraphs: [
        'You must be at least 13 years old to use Readora. If you are under the age of majority in your country, '
            'please use the app with the permission of a parent or guardian.',
      ],
    ),
    LegalSection(
      'Your account',
      bullets: [
        'Give accurate information and keep it up to date.',
        'Keep your login details safe. You are responsible for activity on your account.',
        'Tell us right away if you think someone else is using your account.',
        'You can delete your account at any time from Profile.',
      ],
    ),
    LegalSection(
      'Using Readora',
      paragraphs: ['Readora is for your personal, non-commercial reading. You agree not to:'],
      bullets: [
        'Copy, share, scrape or resell books or other content from the app, except where a book is in the public domain and the law allows it.',
        'Try to bypass Premium access, subscription checks or any security measure.',
        'Reverse engineer, hack, overload or disrupt the app or its servers.',
        'Post reviews that are unlawful, abusive, misleading or that infringe others\' rights.',
      ],
    ),
    LegalSection(
      'Books and content',
      paragraphs: [
        'Books in Readora belong to their authors or publishers, or are in the public domain. '
            'You get a limited, personal, non-transferable right to read them through the app.',
        'The translate feature is machine translation provided for convenience and may contain mistakes.',
      ],
    ),
    LegalSection(
      'Reviews and ratings',
      paragraphs: [
        'You keep ownership of the reviews you write. By posting them you allow Readora to display them in the app. '
            'We may remove content that breaks these Terms.',
      ],
    ),
    LegalSection(
      'Subscriptions and payments',
      bullets: [
        'Free books can be read without a subscription. Premium books need an active subscription.',
        'Premium access lasts for the period you paid for. Prices may change with notice.',
        'Payments are handled by your payment provider and are subject to its terms.',
        'Except where the law says otherwise, payments already made are not refundable.',
      ],
    ),
    LegalSection(
      'Intellectual property',
      paragraphs: [
        'The Readora name, logo, design and software are owned by Readora and protected by law. '
            'These Terms give you no rights to them other than using the app as described here.',
      ],
    ),
    LegalSection(
      'Availability and changes',
      paragraphs: [
        'We work to keep Readora available, but we cannot promise it will always be uninterrupted or error-free. '
            'We may add, change or remove features or books at any time.',
      ],
    ),
    LegalSection(
      'Ending your use',
      paragraphs: [
        'You can stop using Readora at any time. We may suspend or end access if you break these Terms or misuse the app.',
      ],
    ),
    LegalSection(
      'Disclaimer and liability',
      paragraphs: [
        'Readora is provided "as is" and "as available". To the fullest extent the law allows, Readora is not liable '
            'for indirect or consequential loss, or for loss of data, arising from your use of the app.',
      ],
    ),
    LegalSection(
      'Changes to these Terms',
      paragraphs: [
        'We may update these Terms from time to time. If you keep using Readora after a change, you accept the updated Terms.',
      ],
    ),
    LegalSection(
      'Contact us',
      paragraphs: ['Questions about these Terms? Email us at $kSupportEmail.'],
    ),
  ],
);

const LegalDoc _termsBn = LegalDoc(
  lastUpdated: 'নভেম্বর ২০২৬',
  intro:
      'Readora-তে স্বাগতম। Readora অ্যাপ ব্যবহারের সময় এই ব্যবহারের শর্ত প্রযোজ্য। '
      'অ্যাকাউন্ট খুললে বা অ্যাপ ব্যবহার করলে আপনি এই শর্তগুলো মেনে নিচ্ছেন। সম্মত না হলে অনুগ্রহ করে Readora ব্যবহার করবেন না।',
  sections: [
    LegalSection(
      'ব্যবহারের যোগ্যতা',
      paragraphs: [
        'Readora ব্যবহার করতে আপনার বয়স কমপক্ষে ১৩ বছর হতে হবে। আপনার দেশে প্রাপ্তবয়স্ক হওয়ার বয়সের কম হলে অভিভাবকের অনুমতি নিয়ে ব্যবহার করুন।',
      ],
    ),
    LegalSection(
      'আপনার অ্যাকাউন্ট',
      bullets: [
        'সঠিক তথ্য দিন এবং তা হালনাগাদ রাখুন।',
        'লগইনের তথ্য নিরাপদ রাখুন। আপনার অ্যাকাউন্টের সব কাজের দায় আপনার।',
        'অন্য কেউ আপনার অ্যাকাউন্ট ব্যবহার করছে মনে হলে সাথে সাথে আমাদের জানান।',
        'প্রোফাইল থেকে যেকোনো সময় অ্যাকাউন্ট মুছতে পারবেন।',
      ],
    ),
    LegalSection(
      'Readora ব্যবহার',
      paragraphs: ['Readora আপনার ব্যক্তিগত, অবাণিজ্যিক পড়ার জন্য। আপনি রাজি হচ্ছেন যে আপনি:'],
      bullets: [
        'অ্যাপের বই বা অন্য কনটেন্ট কপি, শেয়ার, স্ক্র্যাপ বা বিক্রি করবেন না। তবে পাবলিক ডোমেইনের বই আইনে যতটুকু অনুমোদিত ততটুকু ব্যতিক্রম।',
        'প্রিমিয়াম অ্যাক্সেস, সাবস্ক্রিপশন যাচাই বা কোনো নিরাপত্তা ব্যবস্থা এড়ানোর চেষ্টা করবেন না।',
        'অ্যাপ বা এর সার্ভার রিভার্স ইঞ্জিনিয়ারিং, হ্যাক, অতিরিক্ত চাপ বা বিঘ্ন সৃষ্টি করবেন না।',
        'বেআইনি, আপত্তিকর, বিভ্রান্তিকর বা অন্যের অধিকার লঙ্ঘন করে এমন রিভিউ লিখবেন না।',
      ],
    ),
    LegalSection(
      'বই ও কনটেন্ট',
      paragraphs: [
        'Readora-র বই লেখক বা প্রকাশকের, অথবা পাবলিক ডোমেইনের। অ্যাপের মাধ্যমে পড়ার জন্য আপনি সীমিত, ব্যক্তিগত ও হস্তান্তরের অযোগ্য অধিকার পান।',
        'অনুবাদ সুবিধাটি সুবিধার জন্য যান্ত্রিক অনুবাদ এবং এতে ভুল থাকতে পারে।',
      ],
    ),
    LegalSection(
      'রিভিউ ও রেটিং',
      paragraphs: [
        'আপনার লেখা রিভিউয়ের মালিকানা আপনারই থাকে। পোস্ট করার মাধ্যমে আপনি Readora-কে অ্যাপে তা দেখানোর অনুমতি দিচ্ছেন। এই শর্ত ভাঙলে আমরা কনটেন্ট সরিয়ে দিতে পারি।',
      ],
    ),
    LegalSection(
      'সাবস্ক্রিপশন ও পেমেন্ট',
      bullets: [
        'ফ্রি বই সাবস্ক্রিপশন ছাড়াই পড়া যায়। প্রিমিয়াম বইয়ের জন্য সচল সাবস্ক্রিপশন লাগে।',
        'আপনি যে সময়ের জন্য টাকা দিয়েছেন, প্রিমিয়াম অ্যাক্সেস সেই সময় পর্যন্ত থাকবে। জানিয়ে মূল্য বদলানো হতে পারে।',
        'পেমেন্ট আপনার পেমেন্ট প্রদানকারী সামলায় এবং তাদের শর্ত প্রযোজ্য।',
        'আইনে অন্যরকম না থাকলে দেওয়া পেমেন্ট ফেরতযোগ্য নয়।',
      ],
    ),
    LegalSection(
      'মেধাস্বত্ব',
      paragraphs: [
        'Readora নাম, লোগো, ডিজাইন ও সফটওয়্যার Readora-র মালিকানাধীন এবং আইনে সুরক্ষিত। এই শর্তে অ্যাপ ব্যবহার ছাড়া এগুলোর ওপর আপনি অন্য কোনো অধিকার পান না।',
      ],
    ),
    LegalSection(
      'সেবার প্রাপ্যতা ও পরিবর্তন',
      paragraphs: [
        'আমরা Readora চালু রাখতে চেষ্টা করি, তবে সবসময় নিরবচ্ছিন্ন বা ত্রুটিমুক্ত থাকবে এমন নিশ্চয়তা দিতে পারি না। যেকোনো সময় ফিচার বা বই যোগ, পরিবর্তন বা সরানো হতে পারে।',
      ],
    ),
    LegalSection(
      'ব্যবহার বন্ধ করা',
      paragraphs: [
        'আপনি যেকোনো সময় Readora ব্যবহার বন্ধ করতে পারেন। আপনি এই শর্ত ভাঙলে বা অ্যাপের অপব্যবহার করলে আমরা অ্যাক্সেস স্থগিত বা বন্ধ করতে পারি।',
      ],
    ),
    LegalSection(
      'দায় অস্বীকার',
      paragraphs: [
        'Readora "যেমন আছে" ও "যতটুকু পাওয়া যায়" ভিত্তিতে দেওয়া হয়। আইনে যতটুকু অনুমোদিত, অ্যাপ ব্যবহারে সৃষ্ট পরোক্ষ ক্ষতি বা তথ্য হারানোর দায় Readora নেবে না।',
      ],
    ),
    LegalSection(
      'শর্তের পরিবর্তন',
      paragraphs: [
        'আমরা সময়ে সময়ে এই শর্ত হালনাগাদ করতে পারি। পরিবর্তনের পরও Readora ব্যবহার চালিয়ে গেলে নতুন শর্ত মেনে নেওয়া হবে।',
      ],
    ),
    LegalSection(
      'যোগাযোগ',
      paragraphs: ['এই শর্ত নিয়ে প্রশ্ন থাকলে ইমেইল করুন: $kSupportEmail'],
    ),
  ],
);
