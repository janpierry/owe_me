import 'package:owe_me/src/domain/enums/owe_type.dart';

extension OweTypeUi on OweType {
  String get label => switch (this) {
    OweType.debt => 'débito',
    OweType.credit => 'crédito',
  };

  String get labelPlural => '${label}s';
}
