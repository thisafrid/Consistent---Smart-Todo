/// NLP patterns and constants for natural language parsing\nlibrary;\n Indian English and common abbreviation mappings
const Map<String, String> fuzzyMappings = {
  // Tomorrow variations
  'tm': 'tomorrow',
  'tmrw': 'tomorrow',
  'tmr': 'tomorrow',
  'tomo': 'tomorrow',
  'tomm': 'tomorrow',
  'tomorow': 'tomorrow', // Common typo
  'tommorow': 'tomorrow', // Common typo
  'kal': 'tomorrow', // Hindi

  // Today variations
  'tdy': 'today',
  'td': 'today',
  'aaj': 'today', // Hindi

  // Yesterday
  'yday': 'yesterday',
  'yest': 'yesterday',

  // Time shortcuts
  'mrng': 'morning',
  'morn': 'morning',
  'evng': 'evening',
  'eve': 'evening',
  'aftn': 'afternoon',
  'aft': 'afternoon',
  'nite': 'night',
  'nyt': 'night',

  // Common task abbreviations
  'mtg': 'meeting',
  'appt': 'appointment',
  'apt': 'appointment',
  'msg': 'message',
  'pls': 'please',
  'plz': 'please',
  'asap': 'urgent',
  'rn': 'now',
  'mins': 'minutes',
  'hrs': 'hours',
  'min': 'minutes',
  'hr': 'hour',

  // Weekday abbreviations
  'm': 'monday',
  'tu': 'tuesday',
  'w': 'wednesday',
  'th': 'thursday',
  'f': 'friday',
  'sa': 'saturday',
  'su': 'sunday',
};

/// Default times for time-of-day references (in 24-hour format)
const Map<String, int> defaultTimes = {
  'morning': 9, // 9 AM
  'afternoon': 14, // 2 PM
  'evening': 18, // 6 PM
  'night': 21, // 9 PM
  'noon': 12, // 12 PM
  'midnight': 0, // 12 AM
  'eod': 17, // End of day - 5 PM
  'cod': 17, // Close of day - 5 PM
};

/// Priority keywords and their levels (0=none, 1=low, 2=medium, 3=high, 4=urgent)
const Map<String, int> priorityKeywords = {
  // Urgent (4)
  'urgent': 4,
  'asap': 4,
  'critical': 4,
  '!!!': 4,
  'p0': 4,

  // High (3)
  'high': 3,
  'important': 3,
  '!!': 3,
  'p1': 3,

  // Medium (2)
  'medium': 2,
  'med': 2,
  'normal': 2,
  '!': 2,
  'p2': 2,

  // Low (1)
  'low': 1,
  'minor': 1,
  'p3': 1,
};

/// Recurring pattern keywords
const List<String> recurringKeywords = [
  'daily',
  'weekly',
  'monthly',
  'yearly',
  'every',
  'each',
  'repeat',
  'recurring',
];

/// Action verbs that might indicate task type
const Set<String> actionVerbs = {
  'call',
  'email',
  'send',
  'buy',
  'get',
  'pick',
  'drop',
  'meet',
  'review',
  'write',
  'read',
  'check',
  'fix',
  'update',
  'create',
  'schedule',
  'book',
  'cancel',
  'finish',
  'complete',
  'submit',
  'prepare',
  'clean',
  'organize',
  'pay',
  'remind',
};

/// Weekday names and their DateTime weekday values (1=Monday, 7=Sunday)
const Map<String, int> weekdayValues = {
  'monday': 1,
  'mon': 1,
  'tuesday': 2,
  'tue': 2,
  'tues': 2,
  'wednesday': 3,
  'wed': 3,
  'thursday': 4,
  'thu': 4,
  'thur': 4,
  'thurs': 4,
  'friday': 5,
  'fri': 5,
  'saturday': 6,
  'sat': 6,
  'sunday': 7,
  'sun': 7,
};

/// Month names and their values (1-12)
const Map<String, int> monthValues = {
  'january': 1,
  'jan': 1,
  'february': 2,
  'feb': 2,
  'march': 3,
  'mar': 3,
  'april': 4,
  'apr': 4,
  'may': 5,
  'june': 6,
  'jun': 6,
  'july': 7,
  'jul': 7,
  'august': 8,
  'aug': 8,
  'september': 9,
  'sep': 9,
  'sept': 9,
  'october': 10,
  'oct': 10,
  'november': 11,
  'nov': 11,
  'december': 12,
  'dec': 12,
};
