import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/data/models.dart';

extension AllergenLabel on Allergen {
  String label(AppLocalizations l) => switch (this) {
    Allergen.gluten => l.allergen_gluten,
    Allergen.dairy => l.allergen_dairy,
    Allergen.eggs => l.allergen_eggs,
    Allergen.fish => l.allergen_fish,
    Allergen.shellfish => l.allergen_shellfish,
    Allergen.peanuts => l.allergen_peanuts,
    Allergen.treeNuts => l.allergen_treeNuts,
    Allergen.soy => l.allergen_soy,
    Allergen.sesame => l.allergen_sesame,
    Allergen.celery => l.allergen_celery,
    Allergen.mustard => l.allergen_mustard,
    Allergen.sulphites => l.allergen_sulphites,
  };
}

extension DishTagLabel on DishTag {
  String label(AppLocalizations l) => switch (this) {
    DishTag.light => l.tag_light,
    DishTag.healthy => l.tag_healthy,
    DishTag.vegetarian => l.tag_vegetarian,
    DishTag.vegan => l.tag_vegan,
    DishTag.sweet => l.tag_sweet,
    DishTag.hearty => l.tag_hearty,
    DishTag.meat => l.tag_meat,
    DishTag.chicken => l.tag_chicken,
    DishTag.fish => l.tag_fish,
    DishTag.traditional => l.tag_traditional,
    DishTag.spicy => l.tag_spicy,
  };
}
