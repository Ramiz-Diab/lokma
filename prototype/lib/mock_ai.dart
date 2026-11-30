// "ذكاء اصطناعي" محاكى بقواعد بسيطة، منشان النموذج الأولي يشتغل بدون سيرفر.
// بالنسخة الحقيقية: هاي الدوال بتنادي نموذج AI عبر السيرفر.
import 'models.dart';

class AiIntent {
  int? maxPrice;
  final Set<Tag> tags = {};
  final Set<Allergen> exclude = {};
  final List<String> understood = [];
}

class AiResult {
  final Dish dish;
  final List<String> reasons;
  final double score;
  AiResult(this.dish, this.reasons, this.score);
}

class DishDraft {
  final String description, emoji, priceReason;
  final int low, high;
  final Set<Allergen> allergens;
  final Set<Tag> tags;
  DishDraft({
    required this.description,
    required this.emoji,
    required this.priceReason,
    required this.low,
    required this.high,
    required this.allergens,
    required this.tags,
  });
  int get mid => ((low + high) / 2).round();
}

class Forecast {
  final Dish dish;
  final int portions;
  final String reason;
  Forecast(this.dish, this.portions, this.reason);
}

const _weekdays = [
  'الإثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

String tomorrowName() =>
    _weekdays[DateTime.now().add(const Duration(days: 1)).weekday - 1];

const _allergenWords = {
  Allergen.gluten: [
    'غلوتين',
    'جلوتين',
    'قمح',
    'طحين',
    'عجين',
    'فطاير',
    'فطيرة',
    'كبة',
    'برغل',
    'خبز',
    'معكرونة',
    'مكرونة',
    'كنافة',
    'معمول',
    'فريكة',
    'شعيرية',
    'مناقيش',
    'سمبوسك',
  ],
  Allergen.dairy: [
    'حليب',
    'لبن',
    'جبنة',
    'جبن',
    'زبدة',
    'سمنة',
    'لبنة',
    'قشطة',
    'كنافة',
    'شاكرية',
    'منسف',
    'لاكتوز',
  ],
  Allergen.nuts: ['مكسرات', 'لوز', 'جوز', 'صنوبر', 'فستق', 'كاجو'],
  Allergen.eggs: ['بيض', 'عجة', 'كيك'],
  Allergen.sesame: ['سمسم', 'طحينة', 'حمص'],
  Allergen.fish: ['سمك', 'سردين', 'تونة', 'قريدس'],
};

// كلمات بتعني إن الزبون بدّه يتجنّب مادة معيّنة
const _avoidWords = {
  Allergen.gluten: ['غلوتين', 'جلوتين', 'قمح'],
  Allergen.dairy: ['حليب', 'لاكتوز', 'ألبان'],
  Allergen.nuts: ['مكسرات', 'لوز', 'جوز', 'صنوبر', 'فستق'],
  Allergen.eggs: ['بيض'],
  Allergen.sesame: ['سمسم'],
  Allergen.fish: ['سمك'],
};

class MockAi {
  static String _digits(String s) {
    const ar = '٠١٢٣٤٥٦٧٨٩';
    var out = s;
    for (var i = 0; i < 10; i++) {
      out = out.replaceAll(ar[i], '$i');
    }
    return out;
  }

  /// بيفهم طلب الزبون المكتوب بكلماته
  static AiIntent parse(String query) {
    final s = _digits(query.trim().toLowerCase());
    final it = AiIntent();

    final price = RegExp(r'(\d+)').firstMatch(s);
    if (price != null) {
      it.maxPrice = int.parse(price.group(1)!);
      it.understood.add('بأقل من ${it.maxPrice} ₪');
    }

    void kw(List<String> words, Tag t) {
      if (words.any(s.contains)) {
        it.tags.add(t);
        it.understood.add(tagLabels[t]!);
      }
    }

    kw(['خفيف', 'لايت', 'light'], Tag.light);
    kw(['صحي', 'دايت', 'healthy'], Tag.healthy);
    kw(['نباتي', 'بدون لحم', 'vegetarian', 'vegan'], Tag.vegetarian);
    kw(['حلو', 'حلويات', 'تحلاية', 'sweet'], Tag.sweet);
    kw(['مشبع', 'جوعان', 'جوعانة', 'دسم'], Tag.hearty);
    if (!s.contains('بدون لحم')) kw(['لحمة', 'لحم', 'meat'], Tag.meat);
    kw(['جاج', 'دجاج', 'chicken'], Tag.chicken);
    kw(['بلدي', 'زي أكل إمي', 'تراثي', 'ستي', 'سيتي'], Tag.traditional);

    final wantsAvoid = ['بدون', 'حساسية', 'ما بقدر', 'بلا'].any(s.contains);
    if (wantsAvoid) {
      _avoidWords.forEach((a, words) {
        if (words.any(s.contains)) {
          it.exclude.add(a);
          it.understood.add('بدون ${allergenLabels[a]}');
        }
      });
    }
    return it;
  }

  /// بيدوّر بين الأطباق المتوفّرة ويشرح ليش اختار كل طبق
  static List<AiResult> search(
    AiIntent it,
    List<Dish> dishes,
    double Function(Dish) rating,
  ) {
    final out = <AiResult>[];
    for (final d in dishes) {
      if (d.portionsLeft <= 0 && d.tomorrowLeft <= 0) continue;
      if (it.maxPrice != null && d.price > it.maxPrice!) continue;
      if (d.allergens.intersection(it.exclude).isNotEmpty) continue;
      final matched = d.tags.intersection(it.tags);
      if (it.tags.isNotEmpty && matched.isEmpty) continue;

      final reasons = <String>[];
      if (it.maxPrice != null) reasons.add('✓ ${d.price} ₪ ضمن ميزانيتك');
      for (final t in matched) {
        reasons.add('✓ ${tagLabels[t]}');
      }
      for (final a in it.exclude) {
        reasons.add('✓ بدون ${allergenLabels[a]}');
      }
      if (d.portionsLeft <= 0) reasons.add('خلص لليوم، بس فيك تحجز لبكرة');
      final score = matched.length * 10 + rating(d) - d.price / 20;
      out.add(AiResult(d, reasons, score));
    }
    out.sort((a, b) => b.score.compareTo(a.score));
    return out;
  }

  /// توصيات حسب ذوق الزبون وطلباته السابقة
  static List<AiResult> recommend(
    List<Dish> dishes,
    Set<Tag> taste,
    Set<String> orderedKitchens,
    double Function(Dish) rating,
  ) {
    final out = <AiResult>[];
    for (final d in dishes) {
      if (d.portionsLeft <= 0) continue;
      final overlap = d.tags.intersection(taste);
      final reasons = <String>[];
      if (orderedKitchens.contains(d.kitchenId)) {
        reasons.add('من مطبخ طلبت منه قبل');
      }
      if (overlap.contains(Tag.chicken)) {
        reasons.add('لأنك بتحب أطباق الجاج');
      } else if (overlap.contains(Tag.sweet)) {
        reasons.add('لأنك طلبت حلو قبل');
      } else if (overlap.contains(Tag.traditional)) {
        reasons.add('لأنك بتحب الأكل البلدي');
      }
      if (reasons.isEmpty && rating(d) >= 4.8) {
        reasons.add('تقييمه عالي بمنطقتك ⭐');
      }
      if (reasons.isEmpty) continue;
      out.add(AiResult(d, reasons, overlap.length * 10 + rating(d)));
    }
    out.sort((a, b) => b.score.compareTo(a.score));
    return out.take(5).toList();
  }

  /// بيشرح الطبق للزبون بلغة بسيطة
  static String explain(Dish d, Kitchen k) {
    final b = StringBuffer();
    b.writeln('${d.name} من ${k.name} بـ${k.town}.');
    b.writeln();
    b.writeln('المكوّنات الأساسية: ${d.ingredients.join('، ')}.');
    b.writeln();
    if (d.allergens.isEmpty) {
      b.writeln('حسب ${k.cook}، ما فيه مسببات حساسية معروفة.');
    } else {
      final names = d.allergens.map((a) => allergenLabels[a]).join('، ');
      b.writeln('⚠️ فيه: $names. هاي المعلومة أكّدتها ${k.cook} بنفسها.');
    }
    b.writeln();
    if (d.tags.contains(Tag.light)) {
      b.writeln('هاد خيار خفيف، مناسب للغدا السريع أو للعشا.');
    } else if (d.tags.contains(Tag.sweet)) {
      b.writeln('تحلاية، بتمشي كتير مع القهوة أو للضيوف.');
    } else if (d.tags.contains(Tag.hearty)) {
      b.writeln('صحن مشبع، بيكفي لشخص جوعان.');
    }
    if (d.tags.contains(Tag.vegetarian)) b.writeln('ونباتي كمان 🌱');
    return b.toString().trim();
  }

  /// بيكتب وصف للطبق وبيقترح سعر ومسببات حساسية، لصاحب المطبخ
  static DishDraft writeDescription(String name, String notes) {
    final text = '$name $notes';
    final allergens = <Allergen>{};
    _allergenWords.forEach((a, words) {
      if (words.any(text.contains)) allergens.add(a);
    });

    bool has(List<String> w) => w.any(text.contains);
    final sweet = has([
      'حلو',
      'كنافة',
      'معمول',
      'كيك',
      'قطايف',
      'بسبوسة',
      'هريسة',
      'مهلبية',
    ]);
    final hearty = has([
      'لحمة',
      'لحم',
      'منسف',
      'مقلوبة',
      'محشي',
      'ورق',
      'كبة',
      'جاج',
      'دجاج',
      'مسخن',
      'فريكة',
    ]);
    final light = has([
      'سلطة',
      'شوربة',
      'فتوش',
      'حمص',
      'خضار',
      'مجدرة',
      'مجدّرة',
      'تبولة',
    ]);

    late int low, high;
    late String emoji, line;
    final tags = <Tag>{};
    if (sweet) {
      low = 25;
      high = 45;
      emoji = '🍮';
      line = 'تحلاية بتفرّح الضيوف وبتكمّل السهرة 🍯';
      tags.add(Tag.sweet);
    } else if (hearty) {
      low = 45;
      high = 60;
      emoji = '🍲';
      line = 'صحن مشبع ودافي، بيكفي لشخص جوعان.';
      tags.add(Tag.hearty);
    } else if (light) {
      low = 20;
      high = 35;
      emoji = '🥗';
      line = 'خيار خفيف ومنعش لوجبة صحية.';
      tags.addAll({Tag.light, Tag.healthy});
    } else {
      low = 30;
      high = 45;
      emoji = '🍽️';
      line = 'جرّبه ورح ترجعله.';
    }
    tags.add(Tag.traditional);

    final extra = notes.trim().isEmpty ? '' : '، ${notes.trim()}';
    final description =
        '$name بيتي مطبوخ على أصوله$extra. بيتحضّر طازة يوم الطلب وبكمية محدودة، بنفس الطعمة اللي بتطبخيها لعيلتك. $line';

    return DishDraft(
      description: description,
      emoji: emoji,
      low: low,
      high: high,
      priceReason:
          'أطباق مشابهة عند مطابخ بيتية بالناصرة والمنطقة بتنباع بين $low و$high ₪ للصحن. (رقم تقديري بالنموذج الأولي)',
      allergens: allergens,
      tags: tags,
    );
  }

  /// توقّع كم صحن تحضّر بكرة، حتى ما يضيع أكل
  static List<Forecast> forecast(List<Dish> myDishes) {
    final tomorrow = DateTime.now().add(const Duration(days: 1)).weekday;
    final weekend =
        tomorrow == DateTime.friday || tomorrow == DateTime.saturday;
    return myDishes.map((d) {
      final perDay = d.soldThisWeek / 5;
      final n = (perDay * (weekend ? 1.4 : 1.0)).ceil().clamp(2, 30);
      final reason = weekend
          ? 'انباع ${d.soldThisWeek} هالأسبوع، والطلب بيزيد آخر الأسبوع'
          : 'انباع ${d.soldThisWeek} هالأسبوع، يعني تقريباً ${perDay.toStringAsFixed(1)} باليوم';
      return Forecast(d, n, reason);
    }).toList();
  }
}
