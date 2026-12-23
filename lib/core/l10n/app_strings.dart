class AppStrings {
  final bool isAr;
  const AppStrings(this.isAr);

  String t(String ar, String en) => isAr ? ar : en;

  String get appTitle => t('تطبيق الحفر — NWD Pro', 'NWD Drilling Suite');
  String get overview => t('النظرة العامة', 'Overview');
  String get tally => t('حصر المواسير', 'Pipe Tally');
  String get bha => t('مجموعة القاع BHA', 'BHA Builder');
  String get capacity => t('السعات والهيدروليكا', 'Hydraulics');
  String get trip => t('جدول الرحلة Trip', 'Trip Sheet');
  String get pump => t('المضخات والأشواط', 'Pump & Strokes');
  String get driller => t('شاشة الحفار', 'Driller HUD');
  String get alerts => t('التنبيهات والأمان', 'Safety Alerts');
  String get wellSchematic => t('مخطط البئر', 'Well Schematic');
  String get journal => t('يوميات الوردية', 'Shift Journal');
  String get engineering => t('الحاسبات الهندسية', 'Engineering');
  String get handbook => t('كتيب الحفار IFP', 'Handbook');
  String get liveReport => t('التقرير التفاعلي', 'Live Report');
  String get aiAgents => t('الذكاء الاصطناعي والوكلاء', 'AI & Agents');
  String get adminPanel => t('الإدارة والصلاحيات', 'Admin & RBAC');
  String get rigsAndWells => t('الحفارات والآبار', 'Rigs & Wells');
}
