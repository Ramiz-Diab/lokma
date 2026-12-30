import 'package:lokma/data/models.dart';

/// What a request refuses ("بدون مكسرات", "בלי דגים", "nut free"), read on the
/// device for the fallback search when the server can't be reached.
///
/// The word lists and the reading follow the server rules in
/// firebase/functions/src/f1_ai_search (words.ts, refusals.ts, parse-query.ts):
/// a word added there should be added here too.
class Refusals {
  final Set<Allergen> allergens;
  final Set<DishTag> tags;

  /// Refused words that name no allergen or category ("بدون بصل").
  final Set<String> words;

  /// The words of the request that are not refused and carry a meaning.
  final Set<String> wanted;

  const Refusals(this.allergens, this.tags, this.words, this.wanted);

  bool get isEmpty => allergens.isEmpty && tags.isEmpty && words.isEmpty;

  /// Whether [dish], whose normalized text is [text], has something refused.
  bool hits(Dish dish, String text) =>
      dish.allergens.any(allergens.contains) ||
      dish.tags.any(tags.contains) ||
      words.any((w) => hasWord(text, w));

  /// Reads [s], already normalized by normalizeText().
  factory Refusals.parse(String s) {
    final t = _tokens
        .allMatches(s.replaceAll(_dontWant, ' بدون '))
        .map((m) => m[0]!)
        .toList();
    final refused = <int>{}; // positions in t
    final named = <String>[]; // refused phrases that name a category
    final unknown = <String>{};

    // Takes the phrase starting at j; returns the index after it, or -1 when
    // nothing is refused there. After a comma only a named category continues
    // the list.
    int phrase(int from, {bool afterComma = false, bool attached = false}) {
      var start = from;
      while (start < t.length && _filler.contains(t[start])) {
        start++;
      }
      void addUnknown(int i) {
        var w = t[i];
        if (attached && i == start) w = w.substring(1); // "وثوم"
        unknown.add(w.replaceFirst(RegExp('^ال(?=..)'), ''));
        refused.add(i);
      }

      bool stops(int i) =>
          i >= t.length ||
          _isSep(t[i]) ||
          _isWant(t[i]) ||
          _isNegation(t[i]) ||
          _andOr.contains(t[i]);

      for (var j = start; j - start < 3 && !stops(j); j++) {
        var end = _nameEnd(t, j, _categoryWords);
        if (end < 0) continue;
        // "لحمة حمرا", "لحم بقر": the colour or animal follows the meat.
        if (end < t.length && _redMeat.contains(t[end])) end++;
        named.add(t.sublist(j, end).join(' '));
        refused.addAll([for (var i = j; i < end; i++) i]);
        for (var i = start; i < j; i++) {
          addUnknown(i);
        }
        return end;
      }
      if (afterComma || stops(start)) return -1;
      addUnknown(start); // nothing known: refuse the next word only
      return start + 1;
    }

    for (var i = 0; i < t.length; i++) {
      if (!_isNegation(t[i])) continue;
      var j = phrase(i + 1);
      if (j < 0) continue;
      while (j < t.length) {
        var next = -1;
        if (_andOr.contains(t[j]) || _isSep(t[j])) {
          next = phrase(j + 1, afterComma: _isSep(t[j]));
        } else if (RegExp('^[وו]..').hasMatch(t[j]) && !_isNegation(t[j])) {
          next = phrase(j, attached: true);
        } else {
          // A list with no "and" or comma: "no milk eggs".
          next = _nameEnd(t, j, _allergenWords.values.expand((w) => w));
          if (next > j) {
            named.add(t.sublist(j, next).join(' '));
            refused.addAll([for (var k = j; k < next; k++) k]);
          }
        }
        if (next < 0) break;
        j = next;
      }
      i = j - 1;
    }

    // An allergy statement covers everything it names, with a loose match:
    // excluding too much is the safe side.
    final allergyTalk = _allergyCues.any(s.contains);
    final scope = allergyTalk ? s : named.join(' , ');
    final allergens = {
      for (final e in _allergenWords.entries)
        if (e.value.any(scope.contains)) e.key,
    };
    // Cooks and customers mix up the two kinds of nut (FR-103).
    if (allergens.contains(Allergen.treeNuts) ||
        allergens.contains(Allergen.peanuts)) {
      allergens.addAll(const {Allergen.treeNuts, Allergen.peanuts});
    }

    final tags = {
      for (final e in _tagWords.entries)
        if (named.any((p) => e.value.any((w) => hasWord(p, w)))) e.key,
    };
    final wanted = <String>{
      for (var i = 0; i < t.length; i++)
        if (!refused.contains(i) &&
            t[i].length >= 2 &&
            !_isSep(t[i]) &&
            !_isNegation(t[i]) &&
            !_isWant(t[i]) &&
            !_andOr.contains(t[i]) &&
            !_filler.contains(t[i]) &&
            !_allergyCues.any(t[i].contains) &&
            !(allergyTalk &&
                allergens.any((a) => _allergenWords[a]!.any(t[i].contains))))
          t[i],
    };
    // "No meat" means no chicken either, unless only red meat is refused or
    // chicken is asked for by name.
    final onlyRed = named.any((p) => _redMeat.any((w) => hasWord(p, w)));
    if (onlyRed) {
      tags.add(DishTag.meat);
    } else if (tags.contains(DishTag.meat) &&
        !wanted.any(
          (w) => _tagWords[DishTag.chicken]!.any((c) => hasWord(w, c)),
        )) {
      tags.add(DishTag.chicken);
    }
    return Refusals(allergens, tags, unknown, wanted);
  }
}

/// True when [word] is in [s] as a whole word, with the usual attached prefixes
/// and endings (hasWord() in text.ts).
bool hasWord(String s, String word) => RegExp(
  r'(?<![\p{L}\p{N}])(?:[وف]?(?:ال|بال|لل|[بلك])?|[והבלכמ]{0,2})'
  '${RegExp.escape(word)}'
  r'(?:ه|ات|ين|يه|ים|ות|ה|ית|s|y)?(?![\p{L}\p{N}])',
  unicode: true,
).hasMatch(s);

/// Where a name from [words] starting at t[j] ends (up to 3 words), or -1.
int _nameEnd(List<String> t, int j, Iterable<String> words) {
  for (var len = 3; len >= 1; len--) {
    if (j + len > t.length) continue;
    final span = t.sublist(j, j + len).join(' ');
    if (words.any((w) => w.split(' ').length == len && hasWord(span, w))) {
      return j + len;
    }
  }
  return -1;
}

final _tokens = RegExp(r'[\p{L}\p{N}]+|[,،]', unicode: true);

/// "I don't want" is read as "without".
final _dontWant = RegExp(
  r"(?<![\p{L}\p{N}])(?:(?:ما|مش|مو) (?:بدي|بدنا|بحب|باكل)|لا اريد|من (?:غير|دون)|"
  r"לא (?:רוצה|רוצים|אוהב|אוהבת|אוכל|אוכלת)|(?:do not|don['’]?t) (?:want|like|eat))"
  r'(?![\p{L}\p{N}])',
  unicode: true,
);

bool _isSep(String w) => w == ',' || w == '،';
bool _isNegation(String w) => _negations.contains(
  w.replaceFirst(RegExp('^و(?=بدون|بلا)|^ו(?=בלי|ללא)'), ''),
);
bool _isWant(String w) =>
    _want.contains(w) ||
    _want.contains(w.replaceFirst(RegExp('^[وו](?=..)'), ''));

final _categoryWords = [
  ..._tagWords.values.expand((w) => w),
  ..._allergenWords.values.expand((w) => w),
  ..._redMeat,
];

// All words below are in their normalized form (see normalizeText).
const _negations = {'بدون', 'بلا', 'without', 'no', 'ללא', 'בלי'};
const _allergyCues = ['حساسيه', 'ما بقدر', 'ممنوع', 'free', 'allerg', 'אלרגי'];
const _andOr = {'او', 'و', 'ولا', 'or', 'and', 'או'};
const _want = {
  ...{'بدي', 'بدنا', 'بدك', 'عبالي', 'نفسي', 'بس', 'لكن'},
  ...{'want', 'need', 'but', 'like', 'רוצה', 'רוצים', 'בא', 'אבל'},
};
const _filler = {
  ...{'اي', 'اشي', 'شي', 'في', 'فيه', 'فيها', 'من', 'مع', 'علي', 'عندي', 'انا'},
  ...{'ما', 'بقدر', 'اكل', 'اكله', 'يكون', 'تكون', 'لو', 'سمحت', 'طبق', 'وجبه'},
  ...{'any', 'the', 'to', 'of', 'in', 'it', 'is', 'am', 'im', 'have', 'has'},
  ...{'my', 'me', 'with', 'for', 'some', 'something', 'food', 'dish', 'please'},
  ...{'שום', 'אני', 'משהו', 'עם', 'של', 'לי', 'יש', 'אוכל', 'מנה', 'בבקשה'},
};
const _redMeat = [
  ...['احمر', 'حمرا', 'حمراء', 'red', 'אדום', 'אדומה'],
  ...['beef', 'lamb', 'veal', 'بقر', 'عجل', 'خروف', 'غنم'],
  ...['בקר', 'כבש', 'טלה', 'עגל'],
];
const _tagWords = <DishTag, List<String>>{
  DishTag.light: ['خفيف', 'لايت', 'light', 'קליל', 'קל'],
  DishTag.sweet: [
    'حلو',
    'حلويات',
    'تحليه',
    'sweet',
    'dessert',
    'מתוק',
    'קינוח',
  ],
  DishTag.hearty: ['مشبع', 'دسم', 'hearty', 'filling', 'משביע'],
  DishTag.meat: ['لحمه', 'لحم', 'meat', 'beef', 'בשר'],
  DishTag.chicken: ['جاج', 'دجاج', 'chicken', 'עוף'],
  DishTag.fish: ['سمك', 'fish', 'דג', 'דגים'],
  DishTag.spicy: ['حار', 'حراق', 'spicy', 'hot', 'חריף'],
};
const _allergenWords = <Allergen, List<String>>{
  Allergen.gluten: [
    'غلوتين',
    'جلوتين',
    'قمح',
    'gluten',
    'wheat',
    'גלוטן',
    'חיטה',
  ],
  Allergen.dairy: [
    ...['حليب', 'لاكتوز', 'البان', 'dairy', 'milk', 'lactose', 'חלב', 'לקטוז'],
  ],
  Allergen.eggs: ['بيض', 'egg', 'ביצה', 'ביצים'],
  Allergen.fish: ['سمك', 'fish', 'דג'],
  Allergen.shellfish: [
    ...['قريدس', 'جمبري', 'shellfish', 'shrimp', 'פירות ים', 'שרימפס'],
  ],
  Allergen.peanuts: ['فستق عبيد', 'فول سوداني', 'peanut', 'בוטנים'],
  Allergen.treeNuts: [
    ...['مكسرات', 'لوز', 'جوز', 'صنوبر', 'فستق', 'كاجو', 'nut', 'nuts'],
    ...['almond', 'walnut', 'pine nut', 'אגוזים', 'שקדים', 'צנובר'],
  ],
  Allergen.soy: ['صويا', 'soy', 'סויה'],
  Allergen.sesame: ['سمسم', 'طحينه', 'sesame', 'tahini', 'שומשום', 'טחינה'],
  Allergen.celery: ['كرفس', 'celery', 'סלרי'],
  Allergen.mustard: ['خردل', 'mustard', 'חרדל'],
  Allergen.sulphites: ['كبريتيت', 'sulphite', 'sulfite', 'סולפיט'],
};
