import 'surah_info_model.dart';
import 'surah_info_data_01.dart' as d01;
import 'surah_info_data_02.dart' as d02;
import 'surah_info_data_03.dart' as d03;
import 'surah_info_data_04.dart' as d04;
import 'surah_info_data_05.dart' as d05;
import 'surah_info_data_06.dart' as d06;
import 'surah_info_data_07.dart' as d07;
import 'surah_info_data_08.dart' as d08;
import 'surah_info_data_09.dart' as d09;
import 'surah_info_data_10.dart' as d10;

export 'surah_info_model.dart';

const Map<int, SurahInfo> surahInfoByNumber = {
  ...d01.surahInfoData01,
  ...d02.surahInfoData02,
  ...d03.surahInfoData03,
  ...d04.surahInfoData04,
  ...d05.surahInfoData05,
  ...d06.surahInfoData06,
  ...d07.surahInfoData07,
  ...d08.surahInfoData08,
  ...d09.surahInfoData09,
  ...d10.surahInfoData10,
};

SurahInfo surahInfoFor(int number) => surahInfoByNumber[number]!;
