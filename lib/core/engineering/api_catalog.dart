class PipeSpec {
  final String name;
  final String category; // DP, HWDP, DC, Casing, Bit, Motor, Jar, Stab, MWD
  final double odIn;
  final double idIn;
  final double weightLbFt;
  final double adjWeightLbFt;
  final double wallMm;
  final double inertiaMm4;
  final String grade;
  final String connection;
  final double tjOdIn;
  final double tjIdIn;
  final double makeUpTorqueFtLb;

  const PipeSpec({
    required this.name,
    required this.category,
    required this.odIn,
    required this.idIn,
    required this.weightLbFt,
    double? adjWeightLbFt,
    this.wallMm = 9.0,
    this.inertiaMm4 = 5000000,
    this.grade = 'G-105',
    this.connection = 'NC50',
    this.tjOdIn = 0.0,
    this.tjIdIn = 0.0,
    this.makeUpTorqueFtLb = 0.0,
  }) : adjWeightLbFt = adjWeightLbFt ?? weightLbFt;
}

class EncyclopediaArticle {
  final String code;
  final String badge;
  final String titleAr;
  final String titleEn;
  final String summaryAr;
  final String summaryEn;
  final List<String> keyPointsAr;
  final List<String> keyPointsEn;

  const EncyclopediaArticle({
    required this.code,
    required this.badge,
    required this.titleAr,
    required this.titleEn,
    required this.summaryAr,
    required this.summaryEn,
    required this.keyPointsAr,
    required this.keyPointsEn,
  });
}

class MudWeightingAgent {
  final String id;
  final String nameAr;
  final String nameEn;
  final double sg;
  final double densityPpg;

  const MudWeightingAgent({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.sg,
    required this.densityPpg,
  });
}

/// Complete API / IFP / Drillco Pipe Catalog, Mud Weighting Agents & IADC Drilling Encyclopedia.
class ApiCatalog {
  const ApiCatalog._();

  static const List<MudWeightingAgent> weightingAgents = [
    MudWeightingAgent(id: 'barite', nameAr: 'باريت (Barite SG 4.20)', nameEn: 'Barite (SG 4.20)', sg: 4.20, densityPpg: 35.0),
    MudWeightingAgent(id: 'caco3', nameAr: 'كربونات الكالسيوم (CaCO3 SG 2.70)', nameEn: 'Calcium Carbonate (SG 2.70)', sg: 2.70, densityPpg: 22.5),
    MudWeightingAgent(id: 'hematite', nameAr: 'هيماتيت (Hematite SG 5.00)', nameEn: 'Hematite (SG 5.00)', sg: 5.00, densityPpg: 41.7),
  ];

  static const List<PipeSpec> drillPipes = [
    PipeSpec(name: '2 3/8" DP 4.85#', category: 'DP', odIn: 2.375, idIn: 1.995, weightLbFt: 4.85, adjWeightLbFt: 5.26, wallMm: 4.83, inertiaMm4: 512000, grade: 'E-75', connection: 'NC26 (2 3/8 IF)', tjOdIn: 3.375, tjIdIn: 1.75, makeUpTorqueFtLb: 4200),
    PipeSpec(name: '2 3/8" DP 6.65# (IFP B8)', category: 'DP', odIn: 2.375, idIn: 1.815, weightLbFt: 6.65, adjWeightLbFt: 6.99, wallMm: 7.11, inertiaMm4: 672000, grade: 'G-105', connection: 'NC26 (2 3/8 IF)', tjOdIn: 3.375, tjIdIn: 1.75, makeUpTorqueFtLb: 4800),
    PipeSpec(name: '2 7/8" DP 6.85#', category: 'DP', odIn: 2.875, idIn: 2.441, weightLbFt: 6.85, adjWeightLbFt: 7.50, wallMm: 5.51, inertiaMm4: 1053000, grade: 'E-75', connection: 'NC31 (2 7/8 IF)', tjOdIn: 4.125, tjIdIn: 2.125, makeUpTorqueFtLb: 6800),
    PipeSpec(name: '2 7/8" DP 10.40# (IFP B8)', category: 'DP', odIn: 2.875, idIn: 2.151, weightLbFt: 10.40, adjWeightLbFt: 10.85, wallMm: 9.19, inertiaMm4: 1478000, grade: 'G-105', connection: 'NC31 (2 7/8 IF)', tjOdIn: 4.125, tjIdIn: 2.0, makeUpTorqueFtLb: 7800),
    PipeSpec(name: '3 1/2" DP 9.50#', category: 'DP', odIn: 3.500, idIn: 2.992, weightLbFt: 9.50, adjWeightLbFt: 10.52, wallMm: 6.45, inertiaMm4: 2180000, grade: 'E-75', connection: 'NC38 (3 1/2 IF)', tjOdIn: 4.75, tjIdIn: 2.688, makeUpTorqueFtLb: 11200),
    PipeSpec(name: '3 1/2" DP 13.30# (IFP B8)', category: 'DP', odIn: 3.500, idIn: 2.764, weightLbFt: 13.30, adjWeightLbFt: 13.95, wallMm: 9.35, inertiaMm4: 2855000, grade: 'G-105', connection: 'NC38 (3 1/2 IF)', tjOdIn: 4.75, tjIdIn: 2.688, makeUpTorqueFtLb: 12100),
    PipeSpec(name: '3 1/2" DP 15.50#', category: 'DP', odIn: 3.500, idIn: 2.602, weightLbFt: 15.50, adjWeightLbFt: 16.54, wallMm: 11.40, inertiaMm4: 3240000, grade: 'S-135', connection: 'NC38 (3 1/2 IF)', tjOdIn: 5.0, tjIdIn: 2.438, makeUpTorqueFtLb: 13800),
    PipeSpec(name: '4" DP 14.00# (IFP B9)', category: 'DP', odIn: 4.000, idIn: 3.340, weightLbFt: 14.00, adjWeightLbFt: 15.05, wallMm: 8.38, inertiaMm4: 4120000, grade: 'G-105', connection: 'NC40 (4 FH)', tjOdIn: 5.25, tjIdIn: 2.813, makeUpTorqueFtLb: 15500),
    PipeSpec(name: '4" DP 15.70#', category: 'DP', odIn: 4.000, idIn: 3.240, weightLbFt: 15.70, adjWeightLbFt: 16.80, wallMm: 9.65, inertiaMm4: 4560000, grade: 'S-135', connection: 'NC46 (4 IF)', tjOdIn: 6.0, tjIdIn: 3.25, makeUpTorqueFtLb: 19200),
    PipeSpec(name: '4 1/2" DP 16.60# (IFP B10)', category: 'DP', odIn: 4.500, idIn: 3.826, weightLbFt: 16.60, adjWeightLbFt: 18.37, wallMm: 8.56, inertiaMm4: 6120000, grade: 'G-105', connection: 'NC46 (4 1/2 XH)', tjOdIn: 6.25, tjIdIn: 3.25, makeUpTorqueFtLb: 21800),
    PipeSpec(name: '4 1/2" DP 20.00#', category: 'DP', odIn: 4.500, idIn: 3.640, weightLbFt: 20.00, adjWeightLbFt: 21.58, wallMm: 10.92, inertiaMm4: 7340000, grade: 'S-135', connection: 'NC46 (4 1/2 XH)', tjOdIn: 6.25, tjIdIn: 3.0, makeUpTorqueFtLb: 23600),
    PipeSpec(name: '5" DP 16.25#', category: 'DP', odIn: 5.000, idIn: 4.408, weightLbFt: 16.25, adjWeightLbFt: 17.93, wallMm: 7.52, inertiaMm4: 7740000, grade: 'E-75', connection: 'NC50 (5 XH)', tjOdIn: 6.625, tjIdIn: 3.75, makeUpTorqueFtLb: 26000),
    PipeSpec(name: '5" DP 19.50# (IFP B11)', category: 'DP', odIn: 5.000, idIn: 4.276, weightLbFt: 19.50, adjWeightLbFt: 21.35, wallMm: 9.19, inertiaMm4: 9110000, grade: 'G-105', connection: 'NC50 (5 XH)', tjOdIn: 6.625, tjIdIn: 3.75, makeUpTorqueFtLb: 28500),
    PipeSpec(name: '5" DP 25.60# (IFP B11)', category: 'DP', odIn: 5.000, idIn: 4.000, weightLbFt: 25.60, adjWeightLbFt: 28.07, wallMm: 12.70, inertiaMm4: 11680000, grade: 'S-135', connection: 'NC50 (5 XH)', tjOdIn: 6.625, tjIdIn: 3.0, makeUpTorqueFtLb: 33200),
    PipeSpec(name: '5 1/2" DP 21.90#', category: 'DP', odIn: 5.500, idIn: 4.778, weightLbFt: 21.90, adjWeightLbFt: 23.80, wallMm: 9.17, inertiaMm4: 12540000, grade: 'S-135', connection: '5 1/2 FH', tjOdIn: 7.0, tjIdIn: 4.0, makeUpTorqueFtLb: 36500),
    PipeSpec(name: '5 1/2" DP 24.70#', category: 'DP', odIn: 5.500, idIn: 4.670, weightLbFt: 24.70, adjWeightLbFt: 26.85, wallMm: 10.54, inertiaMm4: 14120000, grade: 'S-135', connection: '5 1/2 FH', tjOdIn: 7.25, tjIdIn: 3.75, makeUpTorqueFtLb: 39800),
    PipeSpec(name: '6 5/8" DP 25.20#', category: 'DP', odIn: 6.625, idIn: 5.965, weightLbFt: 25.20, adjWeightLbFt: 27.60, wallMm: 8.38, inertiaMm4: 21450000, grade: 'S-135', connection: '6 5/8 FH', tjOdIn: 8.0, tjIdIn: 5.0, makeUpTorqueFtLb: 48500),
  ];

  static const List<PipeSpec> bhaComponents = [
    PipeSpec(name: '3 1/2" HWDP 25.3#', category: 'HWDP', odIn: 3.500, idIn: 2.063, weightLbFt: 25.3, connection: 'NC38', tjOdIn: 4.75, makeUpTorqueFtLb: 11500),
    PipeSpec(name: '4" HWDP 29.7#', category: 'HWDP', odIn: 4.000, idIn: 2.563, weightLbFt: 29.7, connection: 'NC40', tjOdIn: 5.25, makeUpTorqueFtLb: 15200),
    PipeSpec(name: '4 1/2" HWDP 41.0#', category: 'HWDP', odIn: 4.500, idIn: 2.750, weightLbFt: 41.0, connection: 'NC46', tjOdIn: 6.25, makeUpTorqueFtLb: 22500),
    PipeSpec(name: '5" HWDP 49.3#', category: 'HWDP', odIn: 5.000, idIn: 3.000, weightLbFt: 49.3, connection: 'NC50', tjOdIn: 6.50, makeUpTorqueFtLb: 29500),
    PipeSpec(name: '4 3/4" DC (2 1/4" ID)', category: 'DC', odIn: 4.750, idIn: 2.250, weightLbFt: 46.8, connection: 'NC38', makeUpTorqueFtLb: 13200),
    PipeSpec(name: '6 1/4" DC (2 13/16" ID)', category: 'DC', odIn: 6.250, idIn: 2.813, weightLbFt: 83.0, connection: 'NC46', makeUpTorqueFtLb: 23500),
    PipeSpec(name: '6 1/2" DC (2 13/16" ID)', category: 'DC', odIn: 6.500, idIn: 2.813, weightLbFt: 91.6, connection: 'NC46', makeUpTorqueFtLb: 26000),
    PipeSpec(name: '6 3/4" DC (2 13/16" ID)', category: 'DC', odIn: 6.750, idIn: 2.813, weightLbFt: 100.6, connection: 'NC50', makeUpTorqueFtLb: 31000),
    PipeSpec(name: '8" DC (2 13/16" ID)', category: 'DC', odIn: 8.000, idIn: 2.813, weightLbFt: 150.0, connection: '6 5/8 Reg', makeUpTorqueFtLb: 53000),
    PipeSpec(name: '9 1/2" DC (3" ID)', category: 'DC', odIn: 9.500, idIn: 3.000, weightLbFt: 217.0, connection: '7 5/8 Reg', makeUpTorqueFtLb: 88000),
    PipeSpec(name: '12 1/4" PDC Bit', category: 'Bit', odIn: 12.250, idIn: 3.000, weightLbFt: 180.0, connection: '6 5/8 Reg'),
    PipeSpec(name: '8 1/2" PDC Bit', category: 'Bit', odIn: 8.500, idIn: 2.500, weightLbFt: 120.0, connection: '4 1/2 Reg'),
    PipeSpec(name: '6 1/8" PDC Bit', category: 'Bit', odIn: 6.125, idIn: 2.000, weightLbFt: 85.0, connection: '3 1/2 Reg'),
    PipeSpec(name: '6 3/4" Mud Motor', category: 'Motor', odIn: 6.750, idIn: 2.813, weightLbFt: 95.0, connection: '4 1/2 IF'),
    PipeSpec(name: '8" Mud Motor', category: 'Motor', odIn: 8.000, idIn: 2.813, weightLbFt: 142.0, connection: '6 5/8 Reg'),
    PipeSpec(name: '6 1/2" Drilling Jar', category: 'Jar', odIn: 6.500, idIn: 2.750, weightLbFt: 88.0, connection: 'NC46'),
    PipeSpec(name: '8 1/2" Stabilizer', category: 'Stab', odIn: 8.500, idIn: 2.813, weightLbFt: 110.0, connection: 'NC46'),
    PipeSpec(name: 'MWD / LWD Collar 6 3/4"', category: 'MWD', odIn: 6.750, idIn: 2.813, weightLbFt: 92.0, connection: 'NC50'),
  ];

  static const List<PipeSpec> casings = [
    PipeSpec(name: '20" Casing 94# (ID 19.124")', category: 'Casing', odIn: 20.0, idIn: 19.124, weightLbFt: 94.0, grade: 'K-55'),
    PipeSpec(name: '13 3/8" Casing 68# (ID 12.415")', category: 'Casing', odIn: 13.375, idIn: 12.415, weightLbFt: 68.0, grade: 'N-80'),
    PipeSpec(name: '9 5/8" Casing 47# (ID 8.681")', category: 'Casing', odIn: 9.625, idIn: 8.681, weightLbFt: 47.0, grade: 'L-80'),
    PipeSpec(name: '9 5/8" Casing 53.5# (ID 8.535")', category: 'Casing', odIn: 9.625, idIn: 8.535, weightLbFt: 53.5, grade: 'P-110'),
    PipeSpec(name: '7" Casing 29# (ID 6.184")', category: 'Casing', odIn: 7.000, idIn: 6.184, weightLbFt: 29.0, grade: 'L-80'),
    PipeSpec(name: '7" Liner 32# (ID 6.094")', category: 'Casing', odIn: 7.000, idIn: 6.094, weightLbFt: 32.0, grade: 'P-110'),
    PipeSpec(name: '5 1/2" Casing 20# (ID 4.778")', category: 'Casing', odIn: 5.500, idIn: 4.778, weightLbFt: 20.0, grade: 'P-110'),
  ];

  static const List<double> commonHoleSizes = [
    26.0, 17.5, 16.0, 12.25, 8.5, 6.125, 6.0, 5.875, 4.75,
  ];

  /// Standard IFP Section D Triplex Pump Output Reference (100% eff, bbl/stk)
  static const List<Map<String, dynamic>> ifpPumpTableD = [
    {'liner': 5.0, 'stroke10': 0.0608, 'stroke12': 0.0729, 'stroke14': 0.0851},
    {'liner': 5.5, 'stroke10': 0.0735, 'stroke12': 0.0882, 'stroke14': 0.1029},
    {'liner': 6.0, 'stroke10': 0.0875, 'stroke12': 0.1050, 'stroke14': 0.1225},
    {'liner': 6.5, 'stroke10': 0.1027, 'stroke12': 0.1232, 'stroke14': 0.1437},
    {'liner': 7.0, 'stroke10': 0.1191, 'stroke12': 0.1429, 'stroke14': 0.1667},
  ];

  /// IADC / IWCF / IFP Drilling Operations Encyclopedia
  static const List<EncyclopediaArticle> iadcEncyclopedia = [
    EncyclopediaArticle(
      code: 'WC-01',
      badge: 'Well Control • IADC / IWCF',
      titleAr: 'إجراءات الإغلاق الفوري للبئر (Hard vs Soft Shut-In)',
      titleEn: 'Well Shut-In Sequence (Hard vs Soft Shut-In)',
      summaryAr: 'التسلسل القياسي لإغلاق البئر عند رصد تدفق أو زيادة في الأحواض أثناء الحفر أو الرحلات.',
      summaryEn: 'Standard rig floor shut-in sequence while drilling and tripping, comparing Hard vs Soft Shut-In.',
      keyPointsAr: [
        '1. أوقف الدوران وارفع الـ Kelly / Top Drive لوضع الـ Tool Joint بمستوى آمن فوق الـ Rotary Table.',
        '2. أوقف المضخات وافتح خط الخنق (HCR) في حالة Soft Shut-In ثم أغلق الـ Annular BOP.',
        '3. سجّل SIDPP و SICP و Pit Gain كل دقيقة حتى تستقر الضغوط (10–15 دقيقة).',
        '4. لا تتجاوز أبداً قيمة MAASP عند الغلاف لتجنب كسر الحذاء (Casing Shoe Fracture).',
      ],
      keyPointsEn: [
        '1. Stop rotation, space out tool joint above rotary table, and shut down mud pumps.',
        '2. Open HCR valve (Soft Shut-In) or close Annular BOP directly (Hard Shut-In), then close remote choke.',
        '3. Record SIDPP, SICP, and Pit Gain every minute until pressures stabilize.',
        '4. Never allow casing pressure to exceed MAASP to avoid fracturing the casing shoe.',
      ],
    ),
    EncyclopediaArticle(
      code: 'OP-02',
      badge: 'Rig Operations • Hydraulics & Tripping',
      titleAr: 'تنظيف البئر والـ ECD وممارسات الرحلات والـ Slug',
      titleEn: 'Hole Cleaning, ECD, Swab/Surge & Dry-Pipe Slug',
      summaryAr: 'إرشادات الحفاظ على سرعة حلقية آمنة، تجنب الشفط والضغط المفاجئ أثناء السحب والإنزال.',
      summaryEn: 'Best practices for annular velocity, swab/surge control, trip tank monitoring, and dry-pipe slugs.',
      keyPointsAr: [
        'حافظ على السرعة الحلقية AV بين 100–220 ft/min في المقاطع الرأسية وأعلى في الآبار المائلة.',
        'راقب مقارنة Trip Tank لكل ستاند — أي انحراف يتجاوز 1.5 bbl يستوجب فحص تدفق فوري (Flow Check).',
        'عند عبور حذاء الغلاف (Casing Shoe) بالـ BHA خفّض سرعة السحب لتقليل خطر الـ Swabbing.',
        'تحقق دائماً من فرق الـ ECD مقابل نافذة ضغط الكسر (Fracture Gradient) في المقاطع الضيقة.',
      ],
      keyPointsEn: [
        'Maintain Annular Velocity (AV) between 100–220 ft/min in vertical sections and higher in deviated wells.',
        'Verify Trip Tank fill-up every stand; any discrepancy > 1.5 bbl requires an immediate Flow Check.',
        'Slow tripping speed when pulling BHA across the Casing Shoe to minimize swab pressures.',
        'Always verify ECD margin against fracture gradient / LOT equivalent mud weight.',
      ],
    ),
    EncyclopediaArticle(
      code: 'SP-03',
      badge: 'Stuck Pipe • Prevention & Freeing',
      titleAr: 'تشخيص آليات الاستعصاء والإجراء الفوري (Pack-Off vs Differential)',
      titleEn: 'Stuck Pipe Diagnosis & Immediate Rig Floor Action',
      summaryAr: 'التصرف الصحيح في أول 5 دقائق يحدد نسبة نجاح تحرير السلسلة بنسبة تتجاوز 70%.',
      summaryEn: 'Correct action in the first 5 minutes determines over 70% of freeing success.',
      keyPointsAr: [
        'الاستعصاء التفاضلي (حركة 0، دوران 0، تدوير طين حر): طبّق عزم خفيف، اضرب Jar لأسفل، وجهّز لطخة تحرير (Spotting Fluid).',
        'تجمع الفتات / الانهيار (Pack-Off — تدوير مسدود): لا ترفع الضغط بشكل مفرط، حاول التدوير ببطء واضرب Jar عكس اتجاه الحركة الأخيرة.',
        'تضيق هندسي / Key Seat (تدوير حر، حركة لأسفل ممكنة): لا تشد لأعلى بقوة! انزل واضرب Jar لأسفل مع تدوير بطيء.',
      ],
      keyPointsEn: [
        'Differential Sticking (No movement, Free circulation): Apply light torque, jar DOWN, spot pipe-freeing pill.',
        'Pack-Off / Bridge (Restricted/Blocked circulation): Avoid excessive SPP, work low pump pressure, jar opposite to last movement.',
        'Wellbore Geometry / Key Seat (Free circulation, Down movement possible): Do NOT overpull up; work & jar DOWN.',
      ],
    ),
    EncyclopediaArticle(
      code: 'CM-04',
      badge: 'Cementing • Primary & Balanced Plugs',
      titleAr: 'سلامة أسمنت الأغلفة وخطر طفو الغلاف (Casing Flotation)',
      titleEn: 'Primary Casing Cementing & Casing Buoyancy Check',
      summaryAr: 'فحص فرق الضغط الهيدروستاتيكي داخل وخارج الغلاف أثناء ضخ الأسمنت الثقيل لتفادي دفع الغلاف للأعلى.',
      summaryEn: 'Checking external slurry hydrostatic pressure vs internal mud pressure to prevent casing float-out.',
      keyPointsAr: [
        'عند ضخ Lead + Tail slurry بوزن أعلى من طين الإزاحة، يرتفع الضغط الخارجي مما يقلل وزن الغلاف المعلق.',
        'تأكد دوماً أن صافي الوزن المعلق أثناء الـ Bump يبقى موجباً بهامش أمان، وإلا ثبت الغلاف بمشابك السطح (Tie-Down).',
        'أضف فواصل (Spacers) متوازنة بين الطين والأسمنت لمنع التلوث وتجلّط الواجهة.',
      ],
      keyPointsEn: [
        'Heavy Lead/Tail cement in the annulus increases external hydrostatic pressure and reduces hook load.',
        'Verify net buoyed casing weight stays safely positive at plug bump; tie down casing if negative.',
        'Use balanced ahead/behind spacers to prevent mud-cement contamination.',
      ],
    ),
  ];
}
