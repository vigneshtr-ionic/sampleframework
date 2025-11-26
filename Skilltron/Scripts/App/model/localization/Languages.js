Utils.namespace("Skilltron.model");

/**
 * An array of language options available for selection.
 * Each language object contains a language code and a display name.
 * The display name may include the language name in the native script.
 *
 * @type {Array<{ lang: string, display: string }>}
 * @see {@link https://en.wikipedia.org/wiki/List_of_ISO_639_language_codes} for a list of ISO 639 language codes.
 * @see {@link https://www.evertype.com/standards/iso639/sign-language.html} for a list of ISO 639 Sign language codes.
 */

Skilltron.model.Languages = [
  { lang: "en", display: "English (UK)" },
  { lang: "en-us", display: "English (US)" },
  { lang: "en-in", display: "English (India)" },
  { lang: "es", display: "Español" },
  { lang: "fr", display: "Français" },
  { lang: "de", display: "German" },
  { lang: "ar", display: "Arabic العربية" },
  { lang: "th", display: "ไทย Thai" },
  { lang: "ch", display: "简体中文版 Chinese" },
  { lang: "jp", display: "日本人 Japanese" },
  { lang: "br", display: "မြန်မာ Burmese" },
  { lang: "km", display: "Khmer (Cambodian)" },
  { lang: "in-hi", display: "हिंदी Hindi" },
  { lang: "in-tl", display: "தமிழ் Tamil" },
  { lang: "in-mr", display: "मराठी Marathi" },
  { lang: "pt", display: "Português" },
  { lang: "bh-ind", display: "Bahasa Indonesia" },
  { lang: "bh-my", display: "Bahasa Malaysia" },
  { lang: "in-tel", display: "తెలుగు Telugu" },
  { lang: "in-mal", display: "മലയാളം Malayalam" },
  { lang: "in-ka", display: "ಕನ್ನಡ Kannada" },
  { lang: "in-gj", display: "ગુજારાથી Gujarati" },
  { lang: "in-oa", display: "ଓଡିଆ Odia" },
  { lang: "in-ben", display: "বাংলা Bengali" },
  { lang: "it", display: "Italiano" },
  { lang: "tr", display: "Türkçe Turkish" },
  { lang: "nl", display: "Nederlands Dutch" },
  { lang: "vi", display: "Tiếng Việt Vietnamese" },
  { lang: "bg", display: "Bulgarian български" },
  { lang: "el", display: "Greek Ελληνικά" },
  { lang: "hu", display: "Hungarian Magyar" },
  { lang: "lt", display: "Lithuanian lietuvių" },
  { lang: "pl", display: "Polish Polski" },
  { lang: "ro", display: "Romanian Română" },
  { lang: "ru", display: "Russian русский" },
  { lang: "pt-br", display: "Português do Brasil" },
  { lang: "as", display: "অসমীয়া Assamese" },
  { lang: "si", display: "සිංහල Sinhala" },
  { lang: "pa", display: "ਪੰਜਾਬੀ Punjabi" },
  { lang: "uz", display: "o'zbek Uzbek" },
  { lang: "ko", display: "한국어 Korean" },
  { lang: "es-us", display: "Spanish (US)" },
  { lang: "fr-ca", display: "French (CA)" },
  { lang: "sgn-in", display: "Indian Sign Language" },
  { lang: "bh-msa", display: "Bahasa Malaysia" }
];

module.exports = Skilltron.model.Languages;
