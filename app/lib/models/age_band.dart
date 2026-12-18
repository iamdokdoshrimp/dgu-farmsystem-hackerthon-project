enum AgeBand {
  preschool,
  lowElem,
  highElem,
  teen;

  int get rank {
    switch (this) {
      case AgeBand.preschool:
        return 0;
      case AgeBand.lowElem:
        return 1;
      case AgeBand.highElem:
        return 2;
      case AgeBand.teen:
        return 3;
    }
  }
}

String ageBandLabel(AgeBand band) {
  switch (band) {
    case AgeBand.preschool:
      return '6살 이하';
    case AgeBand.lowElem:
      return '7~8살';
    case AgeBand.highElem:
      return '9~12살';
    case AgeBand.teen:
      return '13살 이상';
  }
}
