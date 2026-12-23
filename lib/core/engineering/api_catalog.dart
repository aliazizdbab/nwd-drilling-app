class PipeSpec {
  final String name;
  final String category; // DP, HWDP, DC, Casing
  final double odIn;
  final double idIn;
  final double weightLbFt;
  final String grade;
  final String connection;

  const PipeSpec({
    required this.name,
    required this.category,
    required this.odIn,
    required this.idIn,
    required this.weightLbFt,
    this.grade = 'G-105',
    this.connection = 'NC50',
  });
}

/// Standard API / IFP / Drillco Pipe & Casing Reference Catalog.
class ApiCatalog {
  const ApiCatalog._();

  static const List<PipeSpec> drillPipes = [
    PipeSpec(name: '2 7/8" DP 10.40#', category: 'DP', odIn: 2.875, idIn: 2.151, weightLbFt: 10.40, grade: 'G-105', connection: 'NC26'),
    PipeSpec(name: '3 1/2" DP 13.30#', category: 'DP', odIn: 3.500, idIn: 2.764, weightLbFt: 13.30, grade: 'G-105', connection: 'NC38'),
    PipeSpec(name: '3 1/2" DP 15.50#', category: 'DP', odIn: 3.500, idIn: 2.602, weightLbFt: 15.50, grade: 'S-135', connection: 'NC38'),
    PipeSpec(name: '4" DP 14.00#', category: 'DP', odIn: 4.000, idIn: 3.340, weightLbFt: 14.00, grade: 'G-105', connection: 'NC40'),
    PipeSpec(name: '4 1/2" DP 16.60#', category: 'DP', odIn: 4.500, idIn: 3.826, weightLbFt: 16.60, grade: 'G-105', connection: 'NC46'),
    PipeSpec(name: '5" DP 19.50#', category: 'DP', odIn: 5.000, idIn: 4.276, weightLbFt: 19.50, grade: 'G-105', connection: 'NC50'),
    PipeSpec(name: '5" DP 25.60#', category: 'DP', odIn: 5.000, idIn: 4.000, weightLbFt: 25.60, grade: 'S-135', connection: 'NC50'),
    PipeSpec(name: '5 1/2" DP 21.90#', category: 'DP', odIn: 5.500, idIn: 4.778, weightLbFt: 21.90, grade: 'S-135', connection: 'FH5.5'),
  ];

  static const List<PipeSpec> bhaComponents = [
    PipeSpec(name: '5" HWDP 49.3#', category: 'HWDP', odIn: 5.000, idIn: 3.000, weightLbFt: 49.3, connection: 'NC50'),
    PipeSpec(name: '3 1/2" HWDP 25.3#', category: 'HWDP', odIn: 3.500, idIn: 2.063, weightLbFt: 25.3, connection: 'NC38'),
    PipeSpec(name: '4 3/4" DC (2 1/4" ID)', category: 'DC', odIn: 4.750, idIn: 2.250, weightLbFt: 46.8, connection: 'NC38'),
    PipeSpec(name: '6 1/4" DC (2 13/16" ID)', category: 'DC', odIn: 6.250, idIn: 2.813, weightLbFt: 83.0, connection: 'NC46'),
    PipeSpec(name: '6 1/2" DC (2 13/16" ID)', category: 'DC', odIn: 6.500, idIn: 2.813, weightLbFt: 91.6, connection: 'NC46'),
    PipeSpec(name: '8" DC (2 13/16" ID)', category: 'DC', odIn: 8.000, idIn: 2.813, weightLbFt: 150.0, connection: '6 5/8 Reg'),
    PipeSpec(name: '9 1/2" DC (3" ID)', category: 'DC', odIn: 9.500, idIn: 3.000, weightLbFt: 217.0, connection: '7 5/8 Reg'),
    PipeSpec(name: '8 1/2" PDC Bit', category: 'Bit', odIn: 8.500, idIn: 2.500, weightLbFt: 120.0, connection: '4 1/2 Reg'),
    PipeSpec(name: '6 3/4" Mud Motor', category: 'Motor', odIn: 6.750, idIn: 2.813, weightLbFt: 95.0, connection: '4 1/2 IF'),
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
}
