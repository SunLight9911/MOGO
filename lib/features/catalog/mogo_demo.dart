import '../../shared/widgets/chrome/mogo_chrome.dart';

/// One ingredient line on a recipe.
///
/// [name] is the canonical matching key: lowercase, trimmed, single spaces,
/// no amounts or preparation. The same real ingredient uses the same [name]
/// on every recipe so a later pantry match can compare keys directly.
/// [label], [amount], and [unit] are what the cook sees.
class MogoIngredient {
  const MogoIngredient({
    required this.name,
    required this.label,
    required this.note,
    required this.amount,
    required this.unit,
  });

  final String name;
  final String label;
  final String note;
  final double amount;
  final String unit;
}

/// One cooking step. [timerSeconds] is omitted when the step has no countdown.
class MogoRecipeStep {
  const MogoRecipeStep({
    required this.title,
    required this.body,
    required this.timeLabel,
    this.timerSeconds,
    this.tip,
  });

  final String title;
  final String body;
  final String timeLabel;
  final int? timerSeconds;
  final String? tip;
}

class MogoRecipe {
  const MogoRecipe({
    required this.id,
    required this.title,
    required this.blurb,
    required this.cuisine,
    required this.meal,
    required this.level,
    required this.kcal,
    required this.rating,
    required this.image,
    required this.portions,
    required this.baseServings,
    required this.ingredients,
    required this.steps,
    required this.tags,
    this.favorite = false,
  }) : assert(baseServings > 0);

  final String id;
  final String title;
  final String blurb;
  final String cuisine;
  final String meal;
  final String level;
  final int kcal;
  final double rating;
  final String image;
  final String portions;

  /// Portion count the [ingredients] amounts are written for.
  final int baseServings;
  final List<MogoIngredient> ingredients;
  final List<MogoRecipeStep> steps;

  /// Active minutes: step timers added together, nearest minute.
  /// A plating step with no timer does not add time.
  int get minutes {
    final seconds = steps.fold<int>(
      0,
      (total, step) => total + (step.timerSeconds ?? 0),
    );
    return (seconds / 60).round();
  }

  /// Lowercase filter tags. See [MogoDemo.tagVocabulary].
  /// `хурдан` is only valid when [minutes] is at most [MogoDemo.quickMinutes].
  final List<String> tags;
  final bool favorite;
}

abstract final class MogoDemo {
  /// `хурдан` means the recipe's active time is at most this many minutes.
  static const int quickMinutes = 20;

  /// Stable tag vocabulary for later filters. Keep new tags in this list.
  static const List<String> tagVocabulary = <String>[
    'эрүүл',
    'цагаан хоол',
    'хурдан',
    'өглөө',
    'орой',
    'амттан',
    'монгол',
    'итали',
    'ази',
    'махтай',
  ];

  static const List<MogoRecipe> recipes = <MogoRecipe>[
    MogoRecipe(
      id: 'pasta',
      title: 'Тахиатай өтгөн цөцгийтэй паста',
      blurb: 'Өдөр тутамдаа хийхэд хялбар, өтгөн сармистай пармезан цөцгий, анхилуун базилик.',
      cuisine: 'Итали зоог',
      meal: 'Оройн хоол',
      level: 'Хялбар',
      kcal: 580,
      rating: 4.9,
      image: MogoImages.pasta,
      portions: '2 хүний порц',
      baseServings: 2,
      favorite: true,
      tags: <String>['итали', 'махтай', 'орой'],
      ingredients: <MogoIngredient>[
        MogoIngredient(
          name: 'тахианы цээж',
          label: 'Тахианы цээж мах',
          note: 'жижиг шоо дөрвөлжин хэрчсэн',
          amount: 250,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'феттучини',
          label: 'Феттучини гоймон',
          note: 'өндөгтэй паста байвал сайн',
          amount: 200,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'цөцгий',
          label: '33% цөцгий',
          note: 'өтгөн амт өгнө',
          amount: 150,
          unit: 'мл',
        ),
        MogoIngredient(
          name: 'сармис',
          label: 'Сармис',
          note: 'маш нарийн хэрчсэн',
          amount: 2,
          unit: 'хумс',
        ),
        MogoIngredient(
          name: 'пармезан',
          label: 'Пармезан бяслаг',
          note: 'шинэхэн үрсэн',
          amount: 30,
          unit: 'г',
        ),
      ],
      steps: <MogoRecipeStep>[
        MogoRecipeStep(
          title: 'Орцоо бэлдэх',
          body: 'Орцоо бэлдэж, тавгаа дунд гал дээр халаана.',
          timeLabel: '1 мин',
          timerSeconds: 60,
        ),
        MogoRecipeStep(
          title: 'Гоймон чанах',
          body: 'Буцалж буй давстай усанд пастагаа шүдэнд бага зэрэг хатуувтар болтол чанаж шүүнэ.',
          timeLabel: '8 мин',
          timerSeconds: 480,
        ),
        MogoRecipeStep(
          title: 'Тахианы мах шарах',
          body: 'Халуун тавганд тахиагаа алтан шаргал болтол шарж амтална.',
          timeLabel: '7 мин',
          timerSeconds: 420,
        ),
        MogoRecipeStep(
          title: 'Соус бэлтгэх',
          body: 'Сармис, цөцгий, пармезанаар өтгөн соус бэлдэнэ.',
          timeLabel: '4 мин',
          timerSeconds: 240,
          tip: 'Сармисыг түлэхгүй тулд галаа багасгаж, 1 минутаас илүү шарахгүй байх нь чухал.',
        ),
        MogoRecipeStep(
          title: 'Нэгтгэх',
          body: 'Гоймон, тахиа, соусыг нэгтгэж ногоогоор чимж өгнө.',
          timeLabel: 'Бэлэн',
        ),
      ],
    ),
    MogoRecipe(
      id: 'khuushuur',
      title: 'Монгол хуушуур & ногоон цай',
      blurb: 'Шүүслэг мах, шаргал нимгэн гурил.',
      cuisine: 'Уламжлалт',
      meal: 'Өдрийн хоол',
      level: 'Хялбар',
      kcal: 640,
      rating: 4.8,
      image: MogoImages.khuushuur,
      portions: '4 порц',
      baseServings: 4,
      tags: <String>['монгол', 'махтай'],
      ingredients: <MogoIngredient>[
        MogoIngredient(
          name: 'гурил',
          label: 'Хуушуурын гурил',
          note: 'дээд зэргийн улаан буудайн гурил',
          amount: 400,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'үхрийн татсан мах',
          label: 'Үхрийн татсан мах',
          note: 'шүүслэг, хэт өөхгүй',
          amount: 400,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'сонгино',
          label: 'Бөөрөнхий сонгино',
          note: 'жижиглэн хэрчсэн',
          amount: 2,
          unit: 'ш',
        ),
        MogoIngredient(
          name: 'ус',
          label: 'Хүйтэн ус',
          note: 'зуурмагт аажим хийнэ',
          amount: 200,
          unit: 'мл',
        ),
        MogoIngredient(
          name: 'давс',
          label: 'Давс',
          note: 'мах болон зуурмагт',
          amount: 1,
          unit: 'халбага',
        ),
        MogoIngredient(
          name: 'ургамлын тос',
          label: 'Ургамлын тос',
          note: 'гүн шарахад',
          amount: 300,
          unit: 'мл',
        ),
      ],
      steps: <MogoRecipeStep>[
        MogoRecipeStep(
          title: 'Гурилаа зуурах',
          body: 'Гурил, давс, хүйтэн усаар зөөлөн зуурмаг зуураад 10 минут амраана.',
          timeLabel: '10 мин',
          timerSeconds: 600,
        ),
        MogoRecipeStep(
          title: 'Махыг амтлах',
          body: 'Татсан мах, сонгино, давсаа хольж шүүс нь гартал зуурна.',
          timeLabel: '5 мин',
          timerSeconds: 300,
        ),
        MogoRecipeStep(
          title: 'Хуушуур барих',
          body:
              'Зуурмагаа нимгэн элдэж, махаа хийгээд ирмэгийг нь нягт хавчина.',
          timeLabel: '8 мин',
          timerSeconds: 480,
        ),
        MogoRecipeStep(
          title: 'Тосонд шарах',
          body:
              'Халуун тосонд хоёр талыг нь алтан шаргал болтол эргүүлж шарна.',
          timeLabel: '6 мин',
          timerSeconds: 360,
          tip: 'Тос хангалттай халсан үед хуушуур хөвж, доод тал нь жигд шаргална.',
        ),
        MogoRecipeStep(
          title: 'Таваглах',
          body: 'Тосыг нь шүүж, ногоон цайтай хамт халуун өгнө.',
          timeLabel: 'Бэлэн',
        ),
      ],
    ),
    MogoRecipe(
      id: 'noodles',
      title: 'Байцай, тахиатай шарсан гоймон',
      blurb: 'Шаржигнуур ногоо, өтгөн соус.',
      cuisine: 'Хурдан хоол',
      meal: 'Оройн хоол',
      level: 'Хялбар',
      kcal: 520,
      rating: 4.9,
      image: MogoImages.noodles,
      portions: '2 порц',
      baseServings: 2,
      favorite: true,
      tags: <String>['хурдан', 'махтай', 'орой', 'ази'],
      ingredients: <MogoIngredient>[
        MogoIngredient(
          name: 'гоймон',
          label: 'Шарсан гоймон',
          note: 'улаан буудайн, урьдчилан чанасан',
          amount: 200,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'тахианы цээж',
          label: 'Тахианы цээж мах',
          note: 'туузлан хэрчсэн',
          amount: 200,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'байцай',
          label: 'Хятад байцай',
          note: 'бүдүүн хэрчсэн',
          amount: 150,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'шар буурцагны соус',
          label: 'Шар буурцагны соус',
          note: 'давс ихтэй бол бага хийнэ',
          amount: 30,
          unit: 'мл',
        ),
        MogoIngredient(
          name: 'сармис',
          label: 'Сармис',
          note: 'нимгэн хэрчсэн',
          amount: 2,
          unit: 'хумс',
        ),
        MogoIngredient(
          name: 'ургамлын тос',
          label: 'Ургамлын тос',
          note: 'халуун тавганд',
          amount: 20,
          unit: 'мл',
        ),
      ],
      steps: <MogoRecipeStep>[
        MogoRecipeStep(
          title: 'Гоймоноо зөөлрүүлэх',
          body: 'Гоймоныг буцалсан усанд 2 минут дэвтээгээд шүүнэ.',
          timeLabel: '2 мин',
          timerSeconds: 120,
        ),
        MogoRecipeStep(
          title: 'Тахиа шарах',
          body: 'Халуун тосонд тахиагаа өнгө орох хүртэл шарж, соусаа хийнэ.',
          timeLabel: '5 мин',
          timerSeconds: 300,
        ),
        MogoRecipeStep(
          title: 'Байцай нэмэх',
          body: 'Сармис, байцайгаа хийж шаржигнуур хэвээр нь богино хуурна.',
          timeLabel: '3 мин',
          timerSeconds: 180,
          tip: 'Байцайг хэт удаан хуурвал шүүсээ алдаж зөөлөрнө.',
        ),
        MogoRecipeStep(
          title: 'Холих',
          body: 'Гоймоныг соустай хольж, ногоон сонгиноор чимж өгнө.',
          timeLabel: 'Бэлэн',
        ),
      ],
    ),
    MogoRecipe(
      id: 'avocado',
      title: 'Шинэхэн авокадо сэндвич ба өндөг',
      blurb: 'Өглөөний хөнгөн, уурагтай талх.',
      cuisine: 'Өглөөний цай',
      meal: 'Өглөөний цай',
      level: 'Хялбар',
      kcal: 320,
      rating: 4.7,
      image: MogoImages.avocado,
      portions: '1 порц',
      baseServings: 1,
      favorite: true,
      tags: <String>['эрүүл', 'цагаан хоол', 'өглөө', 'хурдан'],
      ingredients: <MogoIngredient>[
        MogoIngredient(
          name: 'авокадо',
          label: 'Боловсорсон авокадо',
          note: 'зөөлөн, хальсалсан',
          amount: 1,
          unit: 'ш',
        ),
        MogoIngredient(
          name: 'өндөг',
          label: 'Өндөг',
          note: 'чанасан эсвэл шарсан',
          amount: 1,
          unit: 'ш',
        ),
        MogoIngredient(
          name: 'талх',
          label: 'Шарсан талх',
          note: 'зузаан зүсэм',
          amount: 2,
          unit: 'зүсэм',
        ),
        MogoIngredient(
          name: 'нимбэг',
          label: 'Нимбэгний шүүс',
          note: 'авокадог харлуулахаас сэргийлнэ',
          amount: 5,
          unit: 'мл',
        ),
        MogoIngredient(
          name: 'давс',
          label: 'Давс',
          note: 'чимх',
          amount: 1,
          unit: 'чимх',
        ),
      ],
      steps: <MogoRecipeStep>[
        MogoRecipeStep(
          title: 'Талхаа шарж',
          body: 'Талхны зүсмээ хуурай тавган дээр алтан өнгөтэй болтол шарж авна.',
          timeLabel: '2 мин',
          timerSeconds: 120,
        ),
        MogoRecipeStep(
          title: 'Өндгөө чанах',
          body: 'Өндгийг буцалсан усанд 7 минут чанаж, хүйтэн усанд дарна.',
          timeLabel: '7 мин',
          timerSeconds: 420,
        ),
        MogoRecipeStep(
          title: 'Авокадог нухах',
          body:
              'Авокадог сэрээтэй нухаж, нимбэг, давс хийж талхан дээр түрхэнэ.',
          timeLabel: '2 мин',
          timerSeconds: 120,
          tip: 'Нимбэгийг түрхсэний дараа шууд идвэл өнгө нь ногоон хэвээр байна.',
        ),
        MogoRecipeStep(
          title: 'Давхарлах',
          body: 'Чанасан өндгийг зүсэж дээр нь тавиад нөгөө талхаар хаана.',
          timeLabel: 'Бэлэн',
        ),
      ],
    ),
    MogoRecipe(
      id: 'teriyaki',
      title: 'Ази маягийн терияки тахиатай будаа',
      blurb: 'Гялалзсан соус, зөөлөн тахиа, будаа.',
      cuisine: 'Хурдан хоол',
      meal: 'Өдрийн хоол',
      level: 'Хялбар',
      kcal: 540,
      rating: 4.9,
      image: MogoImages.teriyaki,
      portions: '2 порц',
      baseServings: 2,
      favorite: true,
      tags: <String>['ази', 'махтай'],
      ingredients: <MogoIngredient>[
        MogoIngredient(
          name: 'тахианы цээж',
          label: 'Тахианы цээж мах',
          note: 'шоолон хэрчсэн',
          amount: 300,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'будаа',
          label: 'Цагаан будаа',
          note: 'угаасан',
          amount: 200,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'терияки соус',
          label: 'Терияки соус',
          note: 'гялалзсан, бага зэрэг чихэрлэг',
          amount: 60,
          unit: 'мл',
        ),
        MogoIngredient(
          name: 'ногоон сонгино',
          label: 'Ногоон сонгино',
          note: 'нарийн хэрчсэн, чимэглэлд',
          amount: 2,
          unit: 'ш',
        ),
        MogoIngredient(
          name: 'сармис',
          label: 'Сармис',
          note: 'шахаж нухсан',
          amount: 1,
          unit: 'хумс',
        ),
        MogoIngredient(
          name: 'кунжут',
          label: 'Кунжутын үр',
          note: 'хуурай шарсан',
          amount: 5,
          unit: 'г',
        ),
      ],
      steps: <MogoRecipeStep>[
        MogoRecipeStep(
          title: 'Будаагаа чанах',
          body: 'Угаасан будаагаа 1:1.2 харьцаатай усанд зөөлөн галаар чанана.',
          timeLabel: '12 мин',
          timerSeconds: 720,
        ),
        MogoRecipeStep(
          title: 'Тахиагаа хуурах',
          body: 'Сармистай халуун тавганд тахиагаа өнгө орох хүртэл хуурна.',
          timeLabel: '6 мин',
          timerSeconds: 360,
        ),
        MogoRecipeStep(
          title: 'Соус шингээх',
          body: 'Терияки соусаа хийж, тахиа гялалзах хүртэл шингээнэ.',
          timeLabel: '3 мин',
          timerSeconds: 180,
          tip: 'Соус шатах дөхвөл нэг халбага ус нэмээд галаа багасгана.',
        ),
        MogoRecipeStep(
          title: 'Таваглах',
          body: 'Будаан дээр тахиагаа тавьж, ногоон сонгино, кунжутаар чимнэ.',
          timeLabel: 'Бэлэн',
        ),
      ],
    ),
    MogoRecipe(
      id: 'salmon',
      title: 'Шарсан салмон загас',
      blurb: 'Шарсан ногоо, зөөлөн салмон.',
      cuisine: 'Эрүүл хоол',
      meal: 'Оройн хоол',
      level: 'Хялбар',
      kcal: 480,
      rating: 4.8,
      image: MogoImages.salmon,
      portions: '1 порц',
      baseServings: 1,
      favorite: true,
      tags: <String>['эрүүл', 'орой'],
      ingredients: <MogoIngredient>[
        MogoIngredient(
          name: 'салмон',
          label: 'Салмон загасны филе',
          note: 'арьстай, ясгүй',
          amount: 180,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'брокколи',
          label: 'Брокколи',
          note: 'жижиг цэцгээр нь хуваасан',
          amount: 120,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'нимбэг',
          label: 'Нимбэг',
          note: 'нимгэн зүсэм',
          amount: 2,
          unit: 'зүсэм',
        ),
        MogoIngredient(
          name: 'оливын тос',
          label: 'Оливын тос',
          note: 'загасыг тослоход',
          amount: 10,
          unit: 'мл',
        ),
        MogoIngredient(
          name: 'давс',
          label: 'Давс',
          note: 'хоёр талд нь',
          amount: 1,
          unit: 'чимх',
        ),
      ],
      steps: <MogoRecipeStep>[
        MogoRecipeStep(
          title: 'Загасыг хатаах',
          body: 'Салмоныг цаасаар дарж хатаагаад давс, оливын тос түрхэнэ.',
          timeLabel: '2 мин',
          timerSeconds: 120,
        ),
        MogoRecipeStep(
          title: 'Арьсыг нь шарах',
          body: 'Халуун тавганд арьсан талаас нь 4 минут хөндөлгүй шарна.',
          timeLabel: '4 мин',
          timerSeconds: 240,
          tip: 'Загасыг эрт эргүүлбэл арьс тавина. Эхний тал хэрчигнэсний дараа эргүүлнэ.',
        ),
        MogoRecipeStep(
          title: 'Нөгөө талыг нь болгох',
          body: 'Эргүүлээд 3 минут, дунд нь бүдэг ягаан үлдээж авна.',
          timeLabel: '3 мин',
          timerSeconds: 180,
        ),
        MogoRecipeStep(
          title: 'Ногоогоо жигнэх',
          body: 'Брокколиг уураар 4 минут болгоод нимбэгтэй хамт тавина.',
          timeLabel: '4 мин',
          timerSeconds: 240,
        ),
      ],
    ),
    MogoRecipe(
      id: 'pesto',
      title: 'Песто соустай ногооны паста',
      blurb: 'Базилик песто, улирлын ногоо.',
      cuisine: 'Итали зоог',
      meal: 'Өдрийн хоол',
      level: 'Хурдан',
      kcal: 430,
      rating: 4.7,
      image: MogoImages.pesto,
      portions: '2 порц',
      baseServings: 2,
      tags: <String>['цагаан хоол', 'эрүүл', 'итали', 'хурдан'],
      ingredients: <MogoIngredient>[
        MogoIngredient(
          name: 'пенне',
          label: 'Пенне паста',
          note: 'богино, ховилтой',
          amount: 200,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'базилик песто',
          label: 'Базилик песто',
          note: 'шинэ эсвэл саванд',
          amount: 80,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'интоор лооль',
          label: 'Интоорын улаан лооль',
          note: 'хагаслан зүссэн',
          amount: 120,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'пармезан',
          label: 'Пармезан бяслаг',
          note: 'үрсэн',
          amount: 20,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'оливын тос',
          label: 'Оливын тос',
          note: 'нэмэлт гялбаа',
          amount: 10,
          unit: 'мл',
        ),
      ],
      steps: <MogoRecipeStep>[
        MogoRecipeStep(
          title: 'Паста чанах',
          body:
              'Давстай буцалсан усанд пеннэгээ багц дээрх хугацаагаар чанана.',
          timeLabel: '9 мин',
          timerSeconds: 540,
        ),
        MogoRecipeStep(
          title: 'Ногоогоо хутгах',
          body: 'Интоор лоолийг оливын тосонд 2 минут бүлээн болгоно.',
          timeLabel: '2 мин',
          timerSeconds: 120,
        ),
        MogoRecipeStep(
          title: 'Песто ороох',
          body: 'Галаас авсан пастанд песто, лооль, чанасан уснаас нэг шанага холино.',
          timeLabel: '1 мин',
          timerSeconds: 60,
          tip: 'Пестог буцалгавал базилик гашуурна. Галаас авсны дараа холино.',
        ),
        MogoRecipeStep(
          title: 'Чимэх',
          body: 'Пармезан үрж, халуун таваглана.',
          timeLabel: 'Бэлэн',
        ),
      ],
    ),
    MogoRecipe(
      id: 'seafood',
      title: 'Далайн гаралтай улаан лоолийн паста',
      blurb: 'Улаан лоолийн соус, далайн амт.',
      cuisine: 'Итали зоог',
      meal: 'Оройн хоол',
      level: 'Дунд',
      kcal: 610,
      rating: 4.8,
      image: MogoImages.seafood,
      portions: '2 порц',
      baseServings: 2,
      tags: <String>['итали', 'орой'],
      ingredients: <MogoIngredient>[
        MogoIngredient(
          name: 'спагетти',
          label: 'Спагетти',
          note: 'хатуу буудайн',
          amount: 200,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'хясаа',
          label: 'Хясаа',
          note: 'цэвэрлэсэн, хаалттайг нь хаяна',
          amount: 150,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'сам хорхой',
          label: 'Сам хорхой',
          note: 'хальс, гэдсийг нь авсан',
          amount: 120,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'улаан лоолийн нухаш',
          label: 'Улаан лоолийн нухаш',
          note: 'соусын суурь',
          amount: 200,
          unit: 'мл',
        ),
        MogoIngredient(
          name: 'сармис',
          label: 'Сармис',
          note: 'нимгэн зүссэн',
          amount: 2,
          unit: 'хумс',
        ),
        MogoIngredient(
          name: 'оливын тос',
          label: 'Оливын тос',
          note: 'анхилуун',
          amount: 20,
          unit: 'мл',
        ),
      ],
      steps: <MogoRecipeStep>[
        MogoRecipeStep(
          title: 'Спагетти чанах',
          body: 'Их усанд давс хийж, спагеттийг шүдэнд бага зэрэг хатуувтар болтол чанана.',
          timeLabel: '9 мин',
          timerSeconds: 540,
        ),
        MogoRecipeStep(
          title: 'Соус буцалгах',
          body: 'Сармисыг тосонд анхилуулж, улаан лоолийн нухаш хийж 6 минут буцалгана.',
          timeLabel: '6 мин',
          timerSeconds: 360,
        ),
        MogoRecipeStep(
          title: 'Далайн бүтээгдэхүүн',
          body: 'Сам хорхой, хясаагаа хийж, хясаа нээгдтэл зөөлөн галаар болгоно.',
          timeLabel: '4 мин',
          timerSeconds: 240,
          tip: 'Нээгдээгүй хясааг идэхгүй. Сам хорхой бурж ирмэгц авна.',
        ),
        MogoRecipeStep(
          title: 'Пастатай нэгтгэх',
          body: 'Шүүсэн спагеттийг соустай хольж, чанасан усаар нягт нь тааруулна.',
          timeLabel: 'Бэлэн',
        ),
      ],
    ),
    MogoRecipe(
      id: 'mushroom',
      title: 'Мөөгтэй цөцгийтэй тальятелле',
      blurb: 'Зөөлөн мөөг, өтгөн цөцгий.',
      cuisine: 'Итали зоог',
      meal: 'Оройн хоол',
      level: 'Хялбар',
      kcal: 560,
      rating: 4.9,
      image: MogoImages.mushroom,
      portions: '2 порц',
      baseServings: 2,
      tags: <String>['цагаан хоол', 'итали', 'орой'],
      ingredients: <MogoIngredient>[
        MogoIngredient(
          name: 'тальятелле',
          label: 'Тальятелле гоймон',
          note: 'өндөгтэй, өргөн',
          amount: 200,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'шампиньон',
          label: 'Шампиньон мөөг',
          note: 'нимгэн зүсмэл',
          amount: 250,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'цөцгий',
          label: '33% цөцгий',
          note: 'соусыг өтгөрүүлнэ',
          amount: 150,
          unit: 'мл',
        ),
        MogoIngredient(
          name: 'сармис',
          label: 'Сармис',
          note: 'нухсан',
          amount: 2,
          unit: 'хумс',
        ),
        MogoIngredient(
          name: 'пармезан',
          label: 'Пармезан бяслаг',
          note: 'үрсэн',
          amount: 25,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'сонгино',
          label: 'Бөөрөнхий сонгино',
          note: 'нарийн хэрчсэн',
          amount: 1,
          unit: 'ш',
        ),
      ],
      steps: <MogoRecipeStep>[
        MogoRecipeStep(
          title: 'Мөөг хатаах',
          body: 'Мөөгийг угааж, цаасан алчуураар хатааж, нимгэн зүснэ.',
          timeLabel: '3 мин',
          timerSeconds: 180,
        ),
        MogoRecipeStep(
          title: 'Гоймон чанах',
          body: 'Тальятеллийг давстай усанд багцын заавраар чанаж шүүнэ.',
          timeLabel: '7 мин',
          timerSeconds: 420,
        ),
        MogoRecipeStep(
          title: 'Цөцгийн соус',
          body: 'Сонгино, сармис, мөөгийг хуураад цөцгий, пармезан хийж өтгөрүүлнэ.',
          timeLabel: '6 мин',
          timerSeconds: 360,
          tip: 'Мөөгийг чихэлгүй хуурвал ус нь ууршиж, шар өнгөтэй болно.',
        ),
        MogoRecipeStep(
          title: 'Хольж өгөх',
          body: 'Гоймоныг соустай нэгтгэж, хар перецээр амтална.',
          timeLabel: 'Бэлэн',
        ),
      ],
    ),
    MogoRecipe(
      id: 'buuz',
      title: 'Шүүслэг гар бууз',
      blurb: 'Гар хийцийн зуурмаг, шүүслэг мах.',
      cuisine: 'Монгол амт',
      meal: 'Өдрийн хоол',
      level: 'Дунд',
      kcal: 700,
      rating: 5.0,
      image: MogoImages.buuz,
      portions: '4 порц',
      baseServings: 4,
      favorite: true,
      tags: <String>['монгол', 'махтай'],
      ingredients: <MogoIngredient>[
        MogoIngredient(
          name: 'гурил',
          label: 'Буузны гурил',
          note: 'дээд зэргийн',
          amount: 500,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'хонины мах',
          label: 'Хонины мах',
          note: 'жижиглэн хэрчсэн, өөхтэй',
          amount: 400,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'сонгино',
          label: 'Бөөрөнхий сонгино',
          note: 'жижиглэн хэрчсэн',
          amount: 2,
          unit: 'ш',
        ),
        MogoIngredient(
          name: 'ус',
          label: 'Бүлээн ус',
          note: 'зуурмаг болон маханд',
          amount: 250,
          unit: 'мл',
        ),
        MogoIngredient(
          name: 'давс',
          label: 'Давс',
          note: 'мах, зуурмагт тусад нь',
          amount: 2,
          unit: 'халбага',
        ),
        MogoIngredient(
          name: 'хар перец',
          label: 'Хар перец',
          note: 'шинэхэн нунтагласан',
          amount: 1,
          unit: 'чимх',
        ),
      ],
      steps: <MogoRecipeStep>[
        MogoRecipeStep(
          title: 'Зуурмаг бэлдэх',
          body: 'Гурил, давс, бүлээн усаар зөөлөн зуурмаг зуураад 20 минут амраана.',
          timeLabel: '20 мин',
          timerSeconds: 1200,
        ),
        MogoRecipeStep(
          title: 'Махаа зуурах',
          body: 'Хонины мах, сонгино, давс, перец, бага зэрэг усаар шүүслэг зуурна.',
          timeLabel: '6 мин',
          timerSeconds: 360,
        ),
        MogoRecipeStep(
          title: 'Бууз барих',
          body: 'Зуурмагаа жижиглэж, махаа хийгээд амсрыг нь дээш нь хураана.',
          timeLabel: '15 мин',
          timerSeconds: 900,
          tip: 'Амсар нь нягт биш бол уур нэвтэрч, шүүс нь гарна.',
        ),
        MogoRecipeStep(
          title: 'Жигнэх',
          body: 'Тосолсон жигнүүрт 18–20 минут, доод тал нь шаргалтах хүртэл жигнэнэ.',
          timeLabel: '20 мин',
          timerSeconds: 1200,
        ),
        MogoRecipeStep(
          title: 'Амрааж өгөх',
          body: 'Жигнүүрээс аваад 2 минут амраасны дараа халуун өгнө.',
          timeLabel: '2 мин',
          timerSeconds: 120,
        ),
      ],
    ),
    MogoRecipe(
      id: 'cake',
      title: 'Жимстэй зөөлөн бялуу',
      blurb: 'Бяслаг, жимс, зөөлөн ёроол.',
      cuisine: 'Амттан',
      meal: 'Амттан',
      level: 'Дунд',
      kcal: 390,
      rating: 4.8,
      image: MogoImages.cake,
      portions: '4 порц',
      baseServings: 4,
      favorite: true,
      tags: <String>['амттан', 'цагаан хоол'],
      ingredients: <MogoIngredient>[
        MogoIngredient(
          name: 'жигнэмэг',
          label: 'Жигнэмэгийн үйрмэг',
          note: 'ёроолын суурь',
          amount: 150,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'маскарпоне',
          label: 'Маскарпоне бяслаг',
          note: 'өрөөний хэмд зөөлрүүлсэн',
          amount: 250,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'цөцгий',
          label: '33% цөцгий',
          note: 'хөөсрөх хүртэл хутгана',
          amount: 100,
          unit: 'мл',
        ),
        MogoIngredient(
          name: 'гүзээлзгэнэ',
          label: 'Шинэ гүзээлзгэнэ',
          note: 'угааж, ишийг нь авсан',
          amount: 150,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'элсэн сахар',
          label: 'Элсэн сахар',
          note: 'бяслагт',
          amount: 40,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'цөцгийн тос',
          label: 'Цөцгийн тос',
          note: 'жигнэмэг наалдуулахад',
          amount: 40,
          unit: 'г',
        ),
      ],
      steps: <MogoRecipeStep>[
        MogoRecipeStep(
          title: 'Ёроол дарах',
          body: 'Жигнэмэгийг хайлсан цөцгийн тостой хольж, хэвэнд нягт дарна.',
          timeLabel: '5 мин',
          timerSeconds: 300,
        ),
        MogoRecipeStep(
          title: 'Бяслагны өтгөн',
          body: 'Маскарпоне, сахар, цөцгийг гөлгөр болтол зөөлөн хутгана.',
          timeLabel: '4 мин',
          timerSeconds: 240,
          tip: 'Цөцгийг хэт хутгавал тос нь ялгарна. Зөөлөн хөдөлгөөнөөр холино.',
        ),
        MogoRecipeStep(
          title: 'Хөргөх',
          body: 'Өтгөнийг ёроол дээр тэгшлээд хөргөгчинд 20 минут тогтооно.',
          timeLabel: '20 мин',
          timerSeconds: 1200,
        ),
        MogoRecipeStep(
          title: 'Жимсээр чимэх',
          body: 'Гүзээлзгэнийг зүсэж дээр нь өрөөд шууд өгнө.',
          timeLabel: 'Бэлэн',
        ),
      ],
    ),
    MogoRecipe(
      id: 'eggs',
      title: 'Өндөг, улаан лоолийн хуурга',
      blurb: 'Гэрийн сонгино, өндөг, улаан лоолийн хурдан амталгаа.',
      cuisine: 'Өглөөний цай',
      meal: 'Өглөөний цай',
      level: 'Хялбар',
      kcal: 280,
      rating: 4.6,
      image: MogoImages.eggs,
      portions: '1 порц',
      baseServings: 1,
      tags: <String>['өглөө', 'хурдан', 'цагаан хоол'],
      ingredients: <MogoIngredient>[
        MogoIngredient(
          name: 'өндөг',
          label: 'Өндөг',
          note: 'өрөмдсөн',
          amount: 2,
          unit: 'ш',
        ),
        MogoIngredient(
          name: 'улаан лооль',
          label: 'Болсон улаан лооль',
          note: 'шоолон хэрчсэн',
          amount: 1,
          unit: 'ш',
        ),
        MogoIngredient(
          name: 'сонгино',
          label: 'Бөөрөнхий сонгино',
          note: 'нарийн хэрчсэн',
          amount: 1,
          unit: 'ш',
        ),
        MogoIngredient(
          name: 'ургамлын тос',
          label: 'Ургамлын тос',
          note: 'хуурахад',
          amount: 10,
          unit: 'мл',
        ),
      ],
      steps: <MogoRecipeStep>[
        MogoRecipeStep(
          title: 'Сонгино хуурах',
          body: 'Тосонд сонгиноо ил тод болтол зөөлөн галаар хуурна.',
          timeLabel: '3 мин',
          timerSeconds: 180,
        ),
        MogoRecipeStep(
          title: 'Лооль нэмэх',
          body: 'Улаан лоолийг хийж, шүүс нь бага зэрэг уурших хүртэл хуурна.',
          timeLabel: '4 мин',
          timerSeconds: 240,
        ),
        MogoRecipeStep(
          title: 'Өндгөө хийх',
          body: 'Өрөмдсөн өндгөө хийж, зөөлөн хутган бүлэгнэтэл болгоно.',
          timeLabel: '2 мин',
          timerSeconds: 120,
          tip: 'Өндгийг хуурай болтол хуурвал резин шиг болно. Бага зэрэг чийгтэй үлдээнэ.',
        ),
        MogoRecipeStep(
          title: 'Амталж өгөх',
          body: 'Давс, перецээр амталж, халуун талхтай өгнө.',
          timeLabel: 'Бэлэн',
        ),
      ],
    ),
    MogoRecipe(
      id: 'soup',
      title: 'Тахиа, бууцайтай өтгөн шөл',
      blurb: 'Хугацаа нь дөхөж буй цөцгий, бууцайгаа шингээх шөл.',
      cuisine: 'Оройн хоол',
      meal: 'Оройн хоол',
      level: 'Дунд зэрэг',
      kcal: 410,
      rating: 4.7,
      image: MogoImages.soup,
      portions: '2 порц',
      baseServings: 2,
      tags: <String>['эрүүл', 'орой'],
      ingredients: <MogoIngredient>[
        MogoIngredient(
          name: 'тахианы цээж',
          label: 'Тахианы цээж мах',
          note: 'чанаад утаслах',
          amount: 200,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'бууцай',
          label: 'Шинэ бууцай',
          note: 'угаасан, бүдүүн ишийг нь авсан',
          amount: 80,
          unit: 'г',
        ),
        MogoIngredient(
          name: 'цөцгий',
          label: '33% цөцгий',
          note: 'шөлийг өтгөрүүлнэ',
          amount: 100,
          unit: 'мл',
        ),
        MogoIngredient(
          name: 'сонгино',
          label: 'Бөөрөнхий сонгино',
          note: 'нарийн хэрчсэн',
          amount: 1,
          unit: 'ш',
        ),
        MogoIngredient(
          name: 'сармис',
          label: 'Сармис',
          note: 'нухсан',
          amount: 1,
          unit: 'хумс',
        ),
        MogoIngredient(
          name: 'төмс',
          label: 'Төмс',
          note: 'жижиг шоо',
          amount: 200,
          unit: 'г',
        ),
      ],
      steps: <MogoRecipeStep>[
        MogoRecipeStep(
          title: 'Сууриа хуурах',
          body: 'Сонгино, сармисыг тосонд ил тод болтол хуурна.',
          timeLabel: '4 мин',
          timerSeconds: 240,
        ),
        MogoRecipeStep(
          title: 'Төмс чанах',
          body: 'Төмс, ус, тахиагаа хийж, төмс зөөлрөх хүртэл буцалгана.',
          timeLabel: '12 мин',
          timerSeconds: 720,
        ),
        MogoRecipeStep(
          title: 'Цөцгий, бууцай',
          body: 'Галаа багасгаж, цөцгий, бууцайгаа хийж 2 минут буцалгана.',
          timeLabel: '2 мин',
          timerSeconds: 120,
          tip: 'Цөцгийг хүчтэй буцалгавал өтгөн нь задрана. Зөөлөн гал дээр хангалттай.',
        ),
        MogoRecipeStep(
          title: 'Амтлах',
          body: 'Давс, перецээр амталж, тахиагаа утаслан аяганд хийж өгнө.',
          timeLabel: 'Бэлэн',
        ),
      ],
    ),
  ];

  static MogoRecipe byId(String id) {
    return recipes.firstWhere(
      (recipe) => recipe.id == id,
      orElse: () => recipes.first,
    );
  }

  static const List<
    ({String name, String note, String amount, bool checked, String group})
  >
  grocery =
      <({String name, String note, String amount, bool checked, String group})>[
        (
          name: 'Сонгино',
          note: '3 ширхэг (Шар сонгино)',
          amount: '3 ш',
          checked: true,
          group: 'Ногоо, жимс',
        ),
        (
          name: 'Сармис',
          note: 'Хөнгөн үнэртүүлэгч',
          amount: '2 хумс',
          checked: false,
          group: 'Ногоо, жимс',
        ),
        (
          name: 'Шинэхэн бууцай',
          note: 'Органик хүлэмжийн',
          amount: '1 багц',
          checked: true,
          group: 'Ногоо, жимс',
        ),
        (
          name: 'Авокадо',
          note: 'Зөөлөн болсон',
          amount: '2 ш',
          checked: true,
          group: 'Ногоо, жимс',
        ),
        (
          name: 'Тахианы цээж мах',
          note: 'Хөргөсөн, шинэ',
          amount: '500 г',
          checked: true,
          group: 'Мах, уураг',
        ),
        (
          name: 'Үхрийн зөөлөн мах',
          note: 'Стейк эсвэл хуурганд',
          amount: '800 г',
          checked: true,
          group: 'Мах, уураг',
        ),
        (
          name: 'Өндөг',
          note: 'Нутгийн органик өндөг',
          amount: '10 ш',
          checked: true,
          group: 'Мах, уураг',
        ),
        (
          name: '33% шингэн цөцгий',
          note: 'Соус болон шөлөнд',
          amount: '200 мл',
          checked: true,
          group: 'Сүү, цагаан идээ',
        ),
        (
          name: 'Пармезан бяслаг',
          note: 'Бүхэл хэсэг (Parmigiano)',
          amount: '100 г',
          checked: true,
          group: 'Сүү, цагаан идээ',
        ),
        (
          name: 'Сүү (Шинэ сүү)',
          note: '3.2% тослогтой',
          amount: '1 л',
          checked: false,
          group: 'Сүү, цагаан идээ',
        ),
        (
          name: 'Pasta (Tagliatelle)',
          note: 'Өндөгтэй хатуу буудайн',
          amount: '200 г',
          checked: false,
          group: 'Үр тариа, амтлагч',
        ),
        (
          name: 'Оливын тос',
          note: 'Хүйтэн шахалтын',
          amount: '1 лонх',
          checked: false,
          group: 'Үр тариа, амтлагч',
        ),
        (
          name: 'Цөцгийн тос',
          note: 'Жорын соуст',
          amount: '20 г',
          checked: false,
          group: 'Сүү, цагаан идээ',
        ),
        (
          name: 'Будаа',
          note: 'Teriyaki-д',
          amount: '400 г',
          checked: false,
          group: 'Үр тариа, амтлагч',
        ),
        (
          name: 'Давс',
          note: 'Амтлагч',
          amount: '1 ш',
          checked: false,
          group: 'Үр тариа, амтлагч',
        ),
      ];
}
