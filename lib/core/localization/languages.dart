const languageNames = {
  'es': 'Español',
  'en': 'English',
  'fr': 'Français',
  'it': 'Italiano',
  'pt': 'Português',
  'ht': 'Kreyòl ayisyen',
  'qu': 'Runasimi',
  'ay': 'Aymar aru',
  'yua': "Maaya t'aan",
  'gn': "Avañe'ẽ",
  'ca': 'Català',
  'gl': 'Galego',
  'de': 'Deutsch',
  'nl': 'Nederlands',
  'el': 'Ελληνικά',
  'ru': 'Русский',
  'uk': 'Українська',
};

bool validLanguage(String? code) =>
    code == 'system' || languageNames.containsKey(code);
