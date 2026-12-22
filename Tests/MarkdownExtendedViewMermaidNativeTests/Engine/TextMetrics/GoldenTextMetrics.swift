// GoldenTextMetrics.swift
// MarkdownExtendedView
//
// Copyright 2025 Christian C. Berclaz
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

// DATA TABLE. One JSON object on each line, made by calling the text functions of
// mermaid-rs-renderer 0.2.2 (commit 25e03e8) from a test inside that crate. Every
// `Float` is given by its bit pattern, so nothing is lost in decimal digits.
//
// Fields that hold results, by `op`:
//   width         glyphs, fast   text_width without and with fast metrics
//                 factors        fallback_text_width
//   average       glyphs, fast   average_char_width without and with fast metrics
//                 limit, fastLimit   max_label_width_px, likewise
//   wrap          lines          wrap_line
//   split         lines          split_lines
//   label         lines, width, height   measure_label
//   labelAtSize   the same       measure_label_with_font_size
//   labelAtWidth  the same       measure_label_with_max_width

enum GoldenTextMetrics {
    static let cases = #"""
        {"op":"width","text":"A","size":1089470464,"glyphs":1084501504,"fast":1083996897,"factors":1083996897}
        {"op":"width","text":"A","size":1096810496,"glyphs":1092172800,"fast":1091701834,"factors":1091701834}
        {"op":"width","text":"g","size":1093664768,"glyphs":1088385024,"fast":1087583028,"factors":1087583028}
        {"op":"width","text":"g","size":1098907648,"glyphs":1092780032,"fast":1092196762,"factors":1092196762}
        {"op":"width","text":"~","size":1095552205,"glyphs":1093376410,"fast":1088988959,"factors":1088988959}
        {"op":"width","text":"~","size":1102944666,"glyphs":1100930356,"fast":1096245944,"factors":1096245944}
        {"op":"width","text":" ","size":1096810496,"glyphs":1083074560,"fast":1082726023,"factors":1082726023}
        {"op":"width","text":" ","size":1111490560,"glyphs":1098129408,"fast":1097531916,"factors":1097531916}
        {"op":"width","text":"@","size":1098907648,"glyphs":1098907648,"fast":1098001678,"factors":1098001678}
        {"op":"width","text":"@","size":1089470464,"glyphs":1089470464,"fast":1088621117,"factors":1088621117}
        {"op":"width","text":"\u007f","size":1102944666,"glyphs":1096047133,"fast":1096245944,"factors":1096245944}
        {"op":"width","text":"\u007f","size":1093664768,"glyphs":1086660280,"fast":1086844830,"factors":1086844830}
        {"op":"width","text":"\u0001","size":1111490560,"glyphs":1104611902,"fast":1104813228,"factors":1104813228}
        {"op":"width","text":"\u0001","size":1095552205,"glyphs":1088774210,"fast":1088988959,"factors":1088988959}
        {"op":"width","text":"\u000d","size":1089470464,"glyphs":1082549862,"fast":1082675692,"factors":1082675692}
        {"op":"width","text":"\u000d","size":1096810496,"glyphs":1090183496,"fast":1090418377,"factors":1090418377}
        {"op":"width","text":"Hello","size":1089470464,"glyphs":1100485760,"fast":1099814666,"factors":1099814666}
        {"op":"width","text":"Hello","size":1093664768,"glyphs":1105136896,"fast":1104152624,"factors":1104152624}
        {"op":"width","text":"Hello","size":1095552205,"glyphs":1107412582,"fast":1106383575,"factors":1106383575}
        {"op":"width","text":"Hello","size":1096810496,"glyphs":1108209920,"fast":1107583565,"factors":1107583565}
        {"op":"width","text":"Hello","size":1098907648,"glyphs":1109538816,"fast":1108822982,"factors":1108822982}
        {"op":"width","text":"Hello","size":1102944666,"glyphs":1114655065,"fast":1113594737,"factors":1113594737}
        {"op":"width","text":"Hello","size":1111490560,"glyphs":1123243008,"fast":1122169257,"factors":1122169257}
        {"op":"width","text":"Hello world","size":1095552205,"glyphs":1116701491,"fast":1116132815,"factors":1116132815}
        {"op":"width","text":"Hello world","size":1102944666,"glyphs":1124392055,"fast":1123657698,"factors":1123657698}
        {"op":"width","text":"a\u000ab","size":1096810496,"glyphs":1099676160,"fast":1103151235,"factors":1103151235}
        {"op":"width","text":"a\u000ab","size":1111490560,"glyphs":1114605568,"fast":1118123852,"factors":1118123852}
        {"op":"width","text":"a\u0009b","size":1098907648,"glyphs":1109473280,"fast":1104955834,"factors":1104955834}
        {"op":"width","text":"a\u0009b","size":1089470464,"glyphs":1100424320,"fast":1095664926,"factors":1095664926}
        {"op":"width","text":"\u0009\u0009","size":1102944666,"glyphs":1114706638,"fast":1104634552,"factors":1104634552}
        {"op":"width","text":"\u0009\u0009","size":1093664768,"glyphs":1105184768,"fast":1095233438,"factors":1095233438}
        {"op":"width","text":"The quick brown fox jumps over the lazy dog","size":1111490560,"glyphs":1149715520,"fast":1149042423,"factors":1149042423}
        {"op":"width","text":"The quick brown fox jumps over the lazy dog","size":1095552205,"glyphs":1133529293,"fast":1132916322,"factors":1132916322}
        {"op":"width","text":"0123456789","size":1089470464,"glyphs":1111416448,"fast":1110287319,"factors":1110287319}
        {"op":"width","text":"0123456789","size":1096810496,"glyphs":1118971136,"fast":1117917282,"factors":1117917282}
        {"op":"width","text":"!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~","size":1093664768,"glyphs":1128597632,"fast":1127563067,"factors":1127563067}
        {"op":"width","text":"!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~","size":1098907648,"glyphs":1133464576,"fast":1132712165,"factors":1132712165}
        {"op":"width","text":"AVAWA To fi ffl","size":1095552205,"glyphs":1119901286,"fast":1119308743,"factors":1119308743}
        {"op":"width","text":"AVAWA To fi ffl","size":1102944666,"glyphs":1127354364,"fast":1126805800,"factors":1126805800}
        {"op":"width","text":"\u00e9","size":1089470464,"glyphs":1083418624,"fast":1083418624,"factors":1082675692}
        {"op":"width","text":"\u00e9","size":1093664768,"glyphs":1087934464,"fast":1087934464,"factors":1086844830}
        {"op":"width","text":"\u00e9","size":1095552205,"glyphs":1090256896,"fast":1090256896,"factors":1088988959}
        {"op":"width","text":"\u00e9","size":1096810496,"glyphs":1091162112,"fast":1091162112,"factors":1090418377}
        {"op":"width","text":"\u00e9","size":1098907648,"glyphs":1092452352,"fast":1092452352,"factors":1091659891}
        {"op":"width","text":"\u00e9","size":1102944666,"glyphs":1097419776,"fast":1097419776,"factors":1096245944}
        {"op":"width","text":"\u00e9","size":1111490560,"glyphs":1106001920,"fast":1106001920,"factors":1104813228}
        {"op":"width","text":"e\u0301","size":1098907648,"glyphs":1100377620,"fast":1100377620,"factors":1100065276}
        {"op":"width","text":"e\u0301","size":1089470464,"glyphs":1091372851,"fast":1091372851,"factors":1091080028}
        {"op":"width","text":"\u00c0\u00c9\u00ce\u00d5\u00dc \u00f1\u00e7\u00df","size":1102944666,"glyphs":1123639777,"fast":1123639777,"factors":1122362327}
        {"op":"width","text":"\u00c0\u00c9\u00ce\u00d5\u00dc \u00f1\u00e7\u00df","size":1093664768,"glyphs":1114078848,"fast":1114078848,"factors":1112893030}
        {"op":"width","text":"na\u00efve caf\u00e9 \u00fcber","size":1111490560,"glyphs":1136329216,"fast":1136329216,"factors":1135932867}
        {"op":"width","text":"na\u00efve caf\u00e9 \u00fcber","size":1095552205,"glyphs":1120369049,"fast":1120369049,"factors":1119946278}
        {"op":"width","text":"\u00ff","size":1089470464,"glyphs":1083049984,"fast":1083049984,"factors":1082675692}
        {"op":"width","text":"\u00ff","size":1096810496,"glyphs":1090818048,"fast":1090818048,"factors":1090418377}
        {"op":"width","text":"\u00a0","size":1093664768,"glyphs":1080018944,"fast":1080018944,"factors":1086844830}
        {"op":"width","text":"\u00a0","size":1098907648,"glyphs":1084407808,"fast":1084407808,"factors":1091659891}
        {"op":"width","text":"\u00ad","size":1095552205,"glyphs":1083428045,"fast":1083428045,"factors":1088988959}
        {"op":"width","text":"\u00ad","size":1102944666,"glyphs":1091097754,"fast":1091097754,"factors":1096245944}
        {"op":"width","text":"a\u00a0b","size":1096810496,"glyphs":1102009344,"fast":1102009344,"factors":1103151235}
        {"op":"width","text":"a\u00a0b","size":1111490560,"glyphs":1117145088,"fast":1117145088,"factors":1118123852}
        {"op":"width","text":"\u2014","size":1098907648,"glyphs":1098907648,"fast":1098907648,"factors":1091659891}
        {"op":"width","text":"\u2014","size":1089470464,"glyphs":1089470464,"fast":1089470464,"factors":1082675692}
        {"op":"width","text":"\u2013","size":1089470464,"glyphs":1081081856,"fast":1081081856,"factors":1082675692}
        {"op":"width","text":"\u2013","size":1093664768,"glyphs":1085276160,"fast":1085276160,"factors":1086844830}
        {"op":"width","text":"\u2013","size":1095552205,"glyphs":1087163597,"fast":1087163597,"factors":1088988959}
        {"op":"width","text":"\u2013","size":1096810496,"glyphs":1088421888,"fast":1088421888,"factors":1090418377}
        {"op":"width","text":"\u2013","size":1098907648,"glyphs":1090519040,"fast":1090519040,"factors":1091659891}
        {"op":"width","text":"\u2013","size":1102944666,"glyphs":1094556058,"fast":1094556058,"factors":1096245944}
        {"op":"width","text":"\u2013","size":1111490560,"glyphs":1103101952,"fast":1103101952,"factors":1104813228}
        {"op":"width","text":"\u201cquoted\u201d","size":1111490560,"glyphs":1130024960,"fast":1130024960,"factors":1129412820}
        {"op":"width","text":"\u201cquoted\u201d","size":1095552205,"glyphs":1114203750,"fast":1114203750,"factors":1113550802}
        {"op":"width","text":"\u2018it\u2019s\u2019","size":1089470464,"glyphs":1098951680,"fast":1098951680,"factors":1101399328}
        {"op":"width","text":"\u2018it\u2019s\u2019","size":1096810496,"glyphs":1106259968,"fast":1106259968,"factors":1109062583}
        {"op":"width","text":"\u2026","size":1093664768,"glyphs":1093664768,"fast":1093664768,"factors":1086844830}
        {"op":"width","text":"\u2026","size":1098907648,"glyphs":1098907648,"fast":1098907648,"factors":1091659891}
        {"op":"width","text":"\u2022","size":1095552205,"glyphs":1089575322,"fast":1089575322,"factors":1088988959}
        {"op":"width","text":"\u2022","size":1102944666,"glyphs":1096788788,"fast":1096788788,"factors":1096245944}
        {"op":"width","text":"\u2030","size":1096810496,"glyphs":1100367872,"fast":1100367872,"factors":1090418377}
        {"op":"width","text":"\u2030","size":1111490560,"glyphs":1115738112,"fast":1115738112,"factors":1104813228}
        {"op":"width","text":"\u20ac100","size":1098907648,"glyphs":1109581824,"fast":1109581824,"factors":1108093173}
        {"op":"width","text":"\u20ac100","size":1089470464,"glyphs":1100526080,"fast":1100526080,"factors":1099130470}
        {"op":"width","text":"\u2122","size":1102944666,"glyphs":1102944666,"fast":1102944666,"factors":1096245944}
        {"op":"width","text":"\u2122","size":1093664768,"glyphs":1093664768,"fast":1093664768,"factors":1086844830}
        {"op":"width","text":"\u2192 \u2190 \u2191 \u2193","size":1111490560,"glyphs":1129227776,"fast":1129227776,"factors":1125719736}
        {"op":"width","text":"\u2192 \u2190 \u2191 \u2193","size":1095552205,"glyphs":1113353420,"fast":1113353420,"factors":1109611512}
        {"op":"width","text":"\u21d2","size":1089470464,"glyphs":1086920704,"fast":1086920704,"factors":1082675692}
        {"op":"width","text":"\u21d2","size":1093664768,"glyphs":1091794944,"fast":1091794944,"factors":1086844830}
        {"op":"width","text":"\u21d2","size":1095552205,"glyphs":1093376410,"fast":1093376410,"factors":1088988959}
        {"op":"width","text":"\u21d2","size":1096810496,"glyphs":1094430720,"fast":1094430720,"factors":1090418377}
        {"op":"width","text":"\u21d2","size":1098907648,"glyphs":1096187904,"fast":1096187904,"factors":1091659891}
        {"op":"width","text":"\u21d2","size":1102944666,"glyphs":1100930356,"fast":1100930356,"factors":1096245944}
        {"op":"width","text":"\u21d2","size":1111490560,"glyphs":1109450752,"fast":1109450752,"factors":1104813228}
        {"op":"width","text":"\u22121","size":1093664768,"glyphs":1099020544,"fast":1099020544,"factors":1093249532}
        {"op":"width","text":"\u22121","size":1098907648,"glyphs":1102884864,"fast":1102884864,"factors":1098303668}
        {"op":"width","text":"\u2260","size":1095552205,"glyphs":1093376410,"fast":1093376410,"factors":1088988959}
        {"op":"width","text":"\u2260","size":1102944666,"glyphs":1100930356,"fast":1100930356,"factors":1096245944}
        {"op":"width","text":"\u2264\u2265","size":1096810496,"glyphs":1102819328,"fast":1102819328,"factors":1098806985}
        {"op":"width","text":"\u2264\u2265","size":1111490560,"glyphs":1117839360,"fast":1117839360,"factors":1113201836}
        {"op":"width","text":"\u25a0\u25cf","size":1098907648,"glyphs":1105764352,"fast":1105764352,"factors":1100048499}
        {"op":"width","text":"\u25a0\u25cf","size":1089470464,"glyphs":1096422912,"fast":1096422912,"factors":1091064300}
        {"op":"width","text":"\u03a9","size":1102944666,"glyphs":1096047133,"fast":1096047133,"factors":1096245944}
        {"op":"width","text":"\u03a9","size":1093664768,"glyphs":1086660280,"fast":1086660280,"factors":1086844830}
        {"op":"width","text":"\u0416\u0438\u0437\u043d\u044c","size":1111490560,"glyphs":1124492903,"fast":1124492903,"factors":1124618732}
        {"op":"width","text":"\u0416\u0438\u0437\u043d\u044c","size":1095552205,"glyphs":1108302889,"fast":1108302889,"factors":1108437107}
        {"op":"width","text":"\u05e2\u05d1\u05e8\u05d9\u05ea","size":1089470464,"glyphs":1101529088,"fast":1101529088,"factors":1101686375}
        {"op":"width","text":"\u05e2\u05d1\u05e8\u05d9\u05ea","size":1096810496,"glyphs":1109183693,"fast":1109183693,"factors":1109330494}
        {"op":"width","text":"\u0928\u092e\u0938\u094d\u0924\u0947","size":1093664768,"glyphs":1108596490,"fast":1108596490,"factors":1108734903}
        {"op":"width","text":"\u0928\u092e\u0938\u094d\u0924\u0947","size":1098907648,"glyphs":1113000509,"fast":1113000509,"factors":1113201837}
        {"op":"width","text":"\uffff","size":1089470464,"glyphs":1083180544,"fast":1083180544,"factors":1082675692}
        {"op":"width","text":"\uffff","size":1093664768,"glyphs":1087585280,"fast":1087585280,"factors":1086844830}
        {"op":"width","text":"\uffff","size":1095552205,"glyphs":1089850573,"fast":1089850573,"factors":1088988959}
        {"op":"width","text":"\uffff","size":1096810496,"glyphs":1090939904,"fast":1090939904,"factors":1090418377}
        {"op":"width","text":"\uffff","size":1098907648,"glyphs":1092198400,"fast":1092198400,"factors":1091659891}
        {"op":"width","text":"\uffff","size":1102944666,"glyphs":1097043610,"fast":1097043610,"factors":1096245944}
        {"op":"width","text":"\uffff","size":1111490560,"glyphs":1105620992,"fast":1105620992,"factors":1104813228}
        {"op":"width","text":"\ufffd","size":1096810496,"glyphs":1090183496,"fast":1090183496,"factors":1090418377}
        {"op":"width","text":"\ufffd","size":1111490560,"glyphs":1104611902,"fast":1104611902,"factors":1104813228}
        {"op":"width","text":"\u200b","size":1098907648,"glyphs":1091525673,"fast":1091525673,"factors":1091659891}
        {"op":"width","text":"\u200b","size":1089470464,"glyphs":1082549862,"fast":1082549862,"factors":1082675692}
        {"op":"width","text":"\u200d","size":1102944666,"glyphs":0,"fast":0,"factors":0}
        {"op":"width","text":"\u200d","size":1093664768,"glyphs":0,"fast":0,"factors":0}
        {"op":"width","text":"\ufe0f","size":1111490560,"glyphs":0,"fast":0,"factors":0}
        {"op":"width","text":"\ufe0f","size":1095552205,"glyphs":0,"fast":0,"factors":0}
        {"op":"width","text":"\u20e3","size":1089470464,"glyphs":0,"fast":0,"factors":0}
        {"op":"width","text":"\u20e3","size":1096810496,"glyphs":0,"fast":0,"factors":0}
        {"op":"width","text":"\u4e2d","size":1093664768,"glyphs":1093664768,"fast":1093664768,"factors":1093664768}
        {"op":"width","text":"\u4e2d","size":1098907648,"glyphs":1098907648,"fast":1098907648,"factors":1098907648}
        {"op":"width","text":"\u4e2d\u6587\u6807\u7b7e","size":1095552205,"glyphs":1112329421,"fast":1112329421,"factors":1112329421}
        {"op":"width","text":"\u4e2d\u6587\u6807\u7b7e","size":1102944666,"glyphs":1119721882,"fast":1119721882,"factors":1119721882}
        {"op":"width","text":"\u65e5\u672c\u8a9e\u30c6\u30ad\u30b9\u30c8","size":1096810496,"glyphs":1120141312,"fast":1120141312,"factors":1120141312}
        {"op":"width","text":"\u65e5\u672c\u8a9e\u30c6\u30ad\u30b9\u30c8","size":1111490560,"glyphs":1135083520,"fast":1135083520,"factors":1135083520}
        {"op":"width","text":"\ud55c\uad6d\uc5b4","size":1089470464,"glyphs":1102315520,"fast":1102315520,"factors":1102315520}
        {"op":"width","text":"\ud55c\uad6d\uc5b4","size":1093664768,"glyphs":1107558400,"fast":1107558400,"factors":1107558400}
        {"op":"width","text":"\ud55c\uad6d\uc5b4","size":1095552205,"glyphs":1108973978,"fast":1108973978,"factors":1108973978}
        {"op":"width","text":"\ud55c\uad6d\uc5b4","size":1096810496,"glyphs":1109917696,"fast":1109917696,"factors":1109917696}
        {"op":"width","text":"\ud55c\uad6d\uc5b4","size":1098907648,"glyphs":1111490560,"fast":1111490560,"factors":1111490560}
        {"op":"width","text":"\ud55c\uad6d\uc5b4","size":1102944666,"glyphs":1116615476,"fast":1116615476,"factors":1116615476}
        {"op":"width","text":"\ud55c\uad6d\uc5b4","size":1111490560,"glyphs":1125122048,"fast":1125122048,"factors":1125122048}
        {"op":"width","text":"\uff21\uff11","size":1102944666,"glyphs":1111333274,"fast":1111333274,"factors":1111333274}
        {"op":"width","text":"\uff21\uff11","size":1093664768,"glyphs":1102053376,"fast":1102053376,"factors":1102053376}
        {"op":"width","text":"\u3002","size":1111490560,"glyphs":1111490560,"fast":1111490560,"factors":1111490560}
        {"op":"width","text":"\u3002","size":1095552205,"glyphs":1095552205,"fast":1095552205,"factors":1095552205}
        {"op":"width","text":"\uff71","size":1089470464,"glyphs":1082549862,"fast":1082549862,"factors":1082675692}
        {"op":"width","text":"\uff71","size":1096810496,"glyphs":1090183496,"fast":1090183496,"factors":1090418377}
        {"op":"width","text":"\ud842\udfb7\u91ce\u5bb6","size":1093664768,"glyphs":1107558400,"fast":1107558400,"factors":1107558400}
        {"op":"width","text":"\ud842\udfb7\u91ce\u5bb6","size":1098907648,"glyphs":1111490560,"fast":1111490560,"factors":1111490560}
        {"op":"width","text":"\ud880\udc00","size":1095552205,"glyphs":1095552205,"fast":1095552205,"factors":1095552205}
        {"op":"width","text":"\ud880\udc00","size":1102944666,"glyphs":1102944666,"fast":1102944666,"factors":1102944666}
        {"op":"width","text":"a\u4e2db\u6587c","size":1096810496,"glyphs":1112844032,"fast":1112844032,"factors":1112486706}
        {"op":"width","text":"a\u4e2db\u6587c","size":1111490560,"glyphs":1127630336,"fast":1127630336,"factors":1127324057}
        {"op":"width","text":"\ud83d\ude42","size":1098907648,"glyphs":1098907648,"fast":1098907648,"factors":1098907648}
        {"op":"width","text":"\ud83d\ude42","size":1089470464,"glyphs":1089470464,"fast":1089470464,"factors":1089470464}
        {"op":"width","text":"\ud83d\ude80 launch","size":1102944666,"glyphs":1121771080,"fast":1121771080,"factors":1121001722}
        {"op":"width","text":"\ud83d\ude80 launch","size":1093664768,"glyphs":1112344192,"fast":1112344192,"factors":1111630021}
        {"op":"width","text":"\u2600","size":1089470464,"glyphs":1089470464,"fast":1089470464,"factors":1089470464}
        {"op":"width","text":"\u2600","size":1093664768,"glyphs":1093664768,"fast":1093664768,"factors":1093664768}
        {"op":"width","text":"\u2600","size":1095552205,"glyphs":1095552205,"fast":1095552205,"factors":1095552205}
        {"op":"width","text":"\u2600","size":1096810496,"glyphs":1096810496,"fast":1096810496,"factors":1096810496}
        {"op":"width","text":"\u2600","size":1098907648,"glyphs":1098907648,"fast":1098907648,"factors":1098907648}
        {"op":"width","text":"\u2600","size":1102944666,"glyphs":1102944666,"fast":1102944666,"factors":1102944666}
        {"op":"width","text":"\u2600","size":1111490560,"glyphs":1111490560,"fast":1111490560,"factors":1111490560}
        {"op":"width","text":"\u2600\ufe0f","size":1089470464,"glyphs":1089470464,"fast":1089470464,"factors":1089470464}
        {"op":"width","text":"\u2600\ufe0f","size":1096810496,"glyphs":1096810496,"fast":1096810496,"factors":1096810496}
        {"op":"width","text":"\u2764\ufe0f","size":1093664768,"glyphs":1093664768,"fast":1093664768,"factors":1093664768}
        {"op":"width","text":"\u2764\ufe0f","size":1098907648,"glyphs":1098907648,"fast":1098907648,"factors":1098907648}
        {"op":"width","text":"\ud83d\udc4d\ud83c\udffd","size":1095552205,"glyphs":1095552205,"fast":1095552205,"factors":1095552205}
        {"op":"width","text":"\ud83d\udc4d\ud83c\udffd","size":1102944666,"glyphs":1102944666,"fast":1102944666,"factors":1102944666}
        {"op":"width","text":"\ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66","size":1096810496,"glyphs":1096810496,"fast":1096810496,"factors":1096810496}
        {"op":"width","text":"\ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66","size":1111490560,"glyphs":1111490560,"fast":1111490560,"factors":1111490560}
        {"op":"width","text":"\ud83c\udde8\ud83c\uddf3","size":1098907648,"glyphs":1098907648,"fast":1098907648,"factors":1098907648}
        {"op":"width","text":"\ud83c\udde8\ud83c\uddf3","size":1089470464,"glyphs":1089470464,"fast":1089470464,"factors":1089470464}
        {"op":"width","text":"\ud83c\udde8","size":1102944666,"glyphs":1102944666,"fast":1102944666,"factors":1102944666}
        {"op":"width","text":"\ud83c\udde8","size":1093664768,"glyphs":1093664768,"fast":1093664768,"factors":1093664768}
        {"op":"width","text":"\ud83c\udde8\ud83c\uddf3\ud83c\uddeb","size":1111490560,"glyphs":1119879168,"fast":1119879168,"factors":1119879168}
        {"op":"width","text":"\ud83c\udde8\ud83c\uddf3\ud83c\uddeb","size":1095552205,"glyphs":1103940813,"fast":1103940813,"factors":1103940813}
        {"op":"width","text":"1\ufe0f\u20e3","size":1089470464,"glyphs":1089470464,"fast":1089470464,"factors":1089470464}
        {"op":"width","text":"1\ufe0f\u20e3","size":1096810496,"glyphs":1096810496,"fast":1096810496,"factors":1096810496}
        {"op":"width","text":"1\u20e3","size":1089470464,"glyphs":1089470464,"fast":1089470464,"factors":1089470464}
        {"op":"width","text":"1\u20e3","size":1093664768,"glyphs":1093664768,"fast":1093664768,"factors":1093664768}
        {"op":"width","text":"1\u20e3","size":1095552205,"glyphs":1095552205,"fast":1095552205,"factors":1095552205}
        {"op":"width","text":"1\u20e3","size":1096810496,"glyphs":1096810496,"fast":1096810496,"factors":1096810496}
        {"op":"width","text":"1\u20e3","size":1098907648,"glyphs":1098907648,"fast":1098907648,"factors":1098907648}
        {"op":"width","text":"1\u20e3","size":1102944666,"glyphs":1102944666,"fast":1102944666,"factors":1102944666}
        {"op":"width","text":"1\u20e3","size":1111490560,"glyphs":1111490560,"fast":1111490560,"factors":1111490560}
        {"op":"width","text":"1\ufe0f","size":1095552205,"glyphs":1090669773,"fast":1090669773,"factors":1084371868}
        {"op":"width","text":"1\ufe0f","size":1102944666,"glyphs":1097941556,"fast":1097941556,"factors":1091971528}
        {"op":"width","text":"#\ufe0f\u20e3*\ufe0f\u20e39\ufe0f\u20e3","size":1096810496,"glyphs":1109917696,"fast":1109917696,"factors":1109917696}
        {"op":"width","text":"#\ufe0f\u20e3*\ufe0f\u20e39\ufe0f\u20e3","size":1111490560,"glyphs":1125122048,"fast":1125122048,"factors":1125122048}
        {"op":"width","text":"\ud83d\ude42\u200d","size":1098907648,"glyphs":1098907648,"fast":1098907648,"factors":1098907648}
        {"op":"width","text":"\ud83d\ude42\u200d","size":1089470464,"glyphs":1089470464,"fast":1089470464,"factors":1089470464}
        {"op":"width","text":"\ud83d\ude42\u200da","size":1102944666,"glyphs":1108927629,"fast":1108927629,"factors":1108537508}
        {"op":"width","text":"\ud83d\ude42\u200da","size":1093664768,"glyphs":1099820288,"fast":1099820288,"factors":1099458150}
        {"op":"width","text":"\ud83c\udffd","size":1111490560,"glyphs":1111490560,"fast":1111490560,"factors":1111490560}
        {"op":"width","text":"\ud83c\udffd","size":1095552205,"glyphs":1095552205,"fast":1095552205,"factors":1095552205}
        {"op":"width","text":"a\ud83c\udffd","size":1089470464,"glyphs":1094813952,"fast":1094813952,"factors":1094320128}
        {"op":"width","text":"a\ud83c\udffd","size":1096810496,"glyphs":1102356992,"fast":1102356992,"factors":1101896089}
        {"op":"width","text":"Done \u2705 ok","size":1093664768,"glyphs":1114644864,"fast":1114644864,"factors":1113786941}
        {"op":"width","text":"Done \u2705 ok","size":1098907648,"glyphs":1118741504,"fast":1118741504,"factors":1118117560}
        {"op":"width","text":"\u27a1","size":1095552205,"glyphs":1095552205,"fast":1095552205,"factors":1095552205}
        {"op":"width","text":"\u27a1","size":1102944666,"glyphs":1102944666,"fast":1102944666,"factors":1102944666}
        {"op":"width","text":"\ud83e\udf00","size":1089470464,"glyphs":1082549862,"fast":1082549862,"factors":1082675692}
        {"op":"width","text":"\ud83e\udf00","size":1093664768,"glyphs":1086660280,"fast":1086660280,"factors":1086844830}
        {"op":"width","text":"\ud83e\udf00","size":1095552205,"glyphs":1088774210,"fast":1088774210,"factors":1088988959}
        {"op":"width","text":"\ud83e\udf00","size":1096810496,"glyphs":1090183496,"fast":1090183496,"factors":1090418377}
        {"op":"width","text":"\ud83e\udf00","size":1098907648,"glyphs":1091525673,"fast":1091525673,"factors":1091659891}
        {"op":"width","text":"\ud83e\udf00","size":1102944666,"glyphs":1096047133,"fast":1096047133,"factors":1096245944}
        {"op":"width","text":"\ud83e\udf00","size":1111490560,"glyphs":1104611902,"fast":1104611902,"factors":1104813228}
        {"op":"width","text":"\u27c0","size":1098907648,"glyphs":1091525673,"fast":1091525673,"factors":1091659891}
        {"op":"width","text":"\u27c0","size":1089470464,"glyphs":1082549862,"fast":1082549862,"factors":1082675692}
        {"op":"width","text":"\u25ff\u2600\u27bf","size":1102944666,"glyphs":1114812449,"fast":1114812449,"factors":1114862152}
        {"op":"width","text":"\u25ff\u2600\u27bf","size":1093664768,"glyphs":1105282990,"fast":1105282990,"factors":1105329128}
        {"op":"width","text":"\u10ff\u1100\u11ff\u1200","size":1111490560,"glyphs":1125499536,"fast":1125499536,"factors":1125549868}
        {"op":"width","text":"\u10ff\u1100\u11ff\u1200","size":1095552205,"glyphs":1109376631,"fast":1109376631,"factors":1109430319}
        {"op":"width","text":"\u2e7f\u2e80\ua4cf\ua4d0","size":1089470464,"glyphs":1102787380,"fast":1102787380,"factors":1102850294}
        {"op":"width","text":"\u2e7f\u2e80\ua4cf\ua4d0","size":1096810496,"glyphs":1110358098,"fast":1110358098,"factors":1110416819}
        {"op":"width","text":"\ua95f\ua960\ua97f\ua980","size":1093664768,"glyphs":1107904430,"fast":1107904430,"factors":1107950568}
        {"op":"width","text":"\ua95f\ua960\ua97f\ua980","size":1098907648,"glyphs":1111993876,"fast":1111993876,"factors":1112060986}
        {"op":"width","text":"\uabff\uac00\ud7ff","size":1095552205,"glyphs":1107497583,"fast":1107497583,"factors":1107524427}
        {"op":"width","text":"\uabff\uac00\ud7ff","size":1102944666,"glyphs":1114812449,"fast":1114812449,"factors":1114862152}
        {"op":"width","text":"\uf8ff\uf900\ufaff\ufb00","size":1096810496,"glyphs":1110358098,"fast":1110358098,"factors":1110416819}
        {"op":"width","text":"\uf8ff\uf900\ufaff\ufb00","size":1111490560,"glyphs":1125499536,"fast":1125499536,"factors":1125549868}
        {"op":"width","text":"\ufe10\ufe1f\ufe20","size":1098907648,"glyphs":1109645066,"fast":1109645066,"factors":1109678621}
        {"op":"width","text":"\ufe10\ufe1f\ufe20","size":1089470464,"glyphs":1100585370,"fast":1100585370,"factors":1100616827}
        {"op":"width","text":"\ufe2f\ufe30\ufe4f\ufe50","size":1089470464,"glyphs":1102787380,"fast":1102787380,"factors":1102850294}
        {"op":"width","text":"\ufe2f\ufe30\ufe4f\ufe50","size":1093664768,"glyphs":1107904430,"fast":1107904430,"factors":1107950568}
        {"op":"width","text":"\ufe2f\ufe30\ufe4f\ufe50","size":1095552205,"glyphs":1109376631,"fast":1109376631,"factors":1109430319}
        {"op":"width","text":"\ufe2f\ufe30\ufe4f\ufe50","size":1096810496,"glyphs":1110358098,"fast":1110358098,"factors":1110416819}
        {"op":"width","text":"\ufe2f\ufe30\ufe4f\ufe50","size":1098907648,"glyphs":1111993876,"fast":1111993876,"factors":1112060986}
        {"op":"width","text":"\ufe2f\ufe30\ufe4f\ufe50","size":1102944666,"glyphs":1116988244,"fast":1116988244,"factors":1117037947}
        {"op":"width","text":"\ufe2f\ufe30\ufe4f\ufe50","size":1111490560,"glyphs":1125499536,"fast":1125499536,"factors":1125549868}
        {"op":"width","text":"\uff00\uff01\uff60\uff61","size":1111490560,"glyphs":1125499536,"fast":1125499536,"factors":1125549868}
        {"op":"width","text":"\uff00\uff01\uff60\uff61","size":1095552205,"glyphs":1109376631,"fast":1109376631,"factors":1109430319}
        {"op":"width","text":"\uffdf\uffe0\uffe6\uffe7","size":1089470464,"glyphs":1102787380,"fast":1102787380,"factors":1102850294}
        {"op":"width","text":"\uffdf\uffe0\uffe6\uffe7","size":1096810496,"glyphs":1110358098,"fast":1110358098,"factors":1110416819}
        {"op":"width","text":"\ud83f\udfff\ud840\udc00\ud87e\ude1f\ud87e\ude20","size":1093664768,"glyphs":1107904430,"fast":1107904430,"factors":1107950568}
        {"op":"width","text":"\ud83f\udfff\ud840\udc00\ud87e\ude1f\ud87e\ude20","size":1098907648,"glyphs":1111993876,"fast":1111993876,"factors":1112060986}
        {"op":"width","text":"\ud87f\udfff\ud880\udc00\ud888\udfaf\ud888\udfb0","size":1095552205,"glyphs":1109376631,"fast":1109376631,"factors":1109430319}
        {"op":"width","text":"\ud87f\udfff\ud880\udc00\ud888\udfaf\ud888\udfb0","size":1102944666,"glyphs":1116988244,"fast":1116988244,"factors":1117037947}
        {"op":"width","text":"\ud83c\udffa\ud83c\udffb","size":1096810496,"glyphs":1096810496,"fast":1096810496,"factors":1096810496}
        {"op":"width","text":"\ud83c\udffa\ud83c\udffb","size":1111490560,"glyphs":1111490560,"fast":1111490560,"factors":1111490560}
        {"op":"width","text":"x\ud83c\udde5\ud83c\udde6","size":1098907648,"glyphs":1109778432,"fast":1109778432,"factors":1109552792}
        {"op":"width","text":"x\ud83c\udde5\ud83c\udde6","size":1089470464,"glyphs":1100710400,"fast":1100710400,"factors":1100498862}
        {"op":"width","text":"mixed ASCII, \u00e9, \u4e2d and \ud83d\ude42 in one line\u000awith a second\u0009line","size":1102944666,"glyphs":1143321233,"fast":1143321233,"factors":1142654199}
        {"op":"width","text":"mixed ASCII, \u00e9, \u4e2d and \ud83d\ude42 in one line\u000awith a second\u0009line","size":1093664768,"glyphs":1134153696,"fast":1134153696,"factors":1133534511}
        {"op":"width","text":"","size":0,"glyphs":0,"fast":0,"factors":0}
        {"op":"width","text":"Hi","size":0,"glyphs":0,"fast":0,"factors":0}
        {"op":"width","text":"\u00e9\u4e2d","size":0,"glyphs":0,"fast":0,"factors":0}
        {"op":"width","text":"","size":2147483648,"glyphs":0,"fast":2147483648,"factors":2147483648}
        {"op":"width","text":"Hi","size":2147483648,"glyphs":0,"fast":2147483648,"factors":2147483648}
        {"op":"width","text":"\u00e9\u4e2d","size":2147483648,"glyphs":0,"fast":0,"factors":2147483648}
        {"op":"width","text":"","size":3225419776,"glyphs":0,"fast":2147483648,"factors":2147483648}
        {"op":"width","text":"Hi","size":3225419776,"glyphs":0,"fast":3225130369,"factors":3225130369}
        {"op":"width","text":"\u00e9\u4e2d","size":3225419776,"glyphs":0,"fast":0,"factors":3231090476}
        {"op":"width","text":"","size":2143289344,"glyphs":0,"fast":2143289344,"factors":2143289344}
        {"op":"width","text":"Hi","size":2143289344,"glyphs":0,"fast":2143289344,"factors":2143289344}
        {"op":"width","text":"\u00e9\u4e2d","size":2143289344,"glyphs":0,"fast":0,"factors":2143289344}
        {"op":"width","text":"","size":2139095040,"glyphs":0,"fast":4290772992,"factors":4290772992}
        {"op":"width","text":"Hi","size":2139095040,"glyphs":2139095040,"fast":2139095040,"factors":2139095040}
        {"op":"width","text":"\u00e9\u4e2d","size":2139095040,"glyphs":2139095040,"fast":2139095040,"factors":2139095040}
        {"op":"width","text":"","size":8388608,"glyphs":0,"fast":0,"factors":0}
        {"op":"width","text":"Hi","size":8388608,"glyphs":8638464,"fast":8195670,"factors":8195670}
        {"op":"width","text":"\u00e9\u4e2d","size":8388608,"glyphs":13549568,"fast":13549568,"factors":13153338}
        {"op":"width","text":"","size":1900671690,"glyphs":0,"fast":0,"factors":0}
        {"op":"width","text":"Hi","size":1900671690,"glyphs":1901065893,"fast":1900367288,"factors":1900367288}
        {"op":"width","text":"\u00e9\u4e2d","size":1900671690,"glyphs":1906514133,"fast":1906514133,"factors":1906201562}
        {"op":"average","size":1089470464,"maxChars":0,"glyphs":1083461898,"fast":1082549862,"limit":1083461898,"fastLimit":1082549862}
        {"op":"average","size":1089470464,"maxChars":1,"glyphs":1083461898,"fast":1082549862,"limit":1083461898,"fastLimit":1082549862}
        {"op":"average","size":1089470464,"maxChars":22,"glyphs":1083461898,"fast":1082549862,"limit":1120661358,"fastLimit":1119407308}
        {"op":"average","size":1089470464,"maxChars":200,"glyphs":1083461898,"fast":1082549862,"limit":1147649696,"fastLimit":1146224639}
        {"op":"average","size":1093664768,"maxChars":0,"glyphs":1087997932,"fast":1086660280,"limit":1087997932,"fastLimit":1086660280}
        {"op":"average","size":1093664768,"maxChars":1,"glyphs":1087997932,"fast":1086660280,"limit":1087997932,"fastLimit":1086660280}
        {"op":"average","size":1093664768,"maxChars":22,"glyphs":1087997932,"fast":1086660280,"limit":1125485938,"fastLimit":1124566302}
        {"op":"average","size":1093664768,"maxChars":200,"glyphs":1087997932,"fast":1086660280,"limit":1151988272,"fastLimit":1150943232}
        {"op":"average","size":1095552205,"maxChars":0,"glyphs":1090330751,"fast":1088774210,"limit":1090330751,"fastLimit":1088774210}
        {"op":"average","size":1095552205,"maxChars":1,"glyphs":1090330751,"fast":1088774210,"limit":1090330751,"fastLimit":1088774210}
        {"op":"average","size":1095552205,"maxChars":22,"glyphs":1090330751,"fast":1088774210,"limit":1127089751,"fastLimit":1126019629}
        {"op":"average","size":1095552205,"maxChars":200,"glyphs":1090330751,"fast":1088774210,"limit":1153810787,"fastLimit":1152594740}
        {"op":"average","size":1096810496,"maxChars":0,"glyphs":1091202501,"fast":1090183496,"limit":1091202501,"fastLimit":1090183496}
        {"op":"average","size":1096810496,"maxChars":1,"glyphs":1091202501,"fast":1090183496,"limit":1091202501,"fastLimit":1090183496}
        {"op":"average","size":1096810496,"maxChars":22,"glyphs":1091202501,"fast":1090183496,"limit":1128158959,"fastLimit":1126988514}
        {"op":"average","size":1096810496,"maxChars":200,"glyphs":1091202501,"fast":1090183496,"limit":1155025796,"fastLimit":1153695744}
        {"op":"average","size":1098907648,"maxChars":0,"glyphs":1092498511,"fast":1091525673,"limit":1092498511,"fastLimit":1091525673}
        {"op":"average","size":1098907648,"maxChars":1,"glyphs":1092498511,"fast":1091525673,"limit":1092498511,"fastLimit":1091525673}
        {"op":"average","size":1098907648,"maxChars":22,"glyphs":1092498511,"fast":1091525673,"limit":1129940973,"fastLimit":1128603320}
        {"op":"average","size":1098907648,"maxChars":200,"glyphs":1092498511,"fast":1091525673,"limit":1157050811,"fastLimit":1155530752}
        {"op":"average","size":1102944666,"maxChars":0,"glyphs":1097488149,"fast":1096047133,"limit":1097488149,"fastLimit":1096047133}
        {"op":"average","size":1102944666,"maxChars":1,"glyphs":1097488149,"fast":1096047133,"limit":1097488149,"fastLimit":1096047133}
        {"op":"average","size":1102944666,"maxChars":22,"glyphs":1097488149,"fast":1096047133,"limit":1134631902,"fastLimit":1133641204}
        {"op":"average","size":1102944666,"maxChars":200,"glyphs":1097488149,"fast":1096047133,"limit":1161237512,"fastLimit":1160111719}
        {"op":"average","size":1111490560,"maxChars":0,"glyphs":1106071158,"fast":1104611902,"limit":1106071158,"fastLimit":1104611902}
        {"op":"average","size":1111490560,"maxChars":1,"glyphs":1106071158,"fast":1104611902,"limit":1106071158,"fastLimit":1104611902}
        {"op":"average","size":1111490560,"maxChars":22,"glyphs":1106071158,"fast":1104611902,"limit":1143154161,"fastLimit":1142150923}
        {"op":"average","size":1111490560,"maxChars":200,"glyphs":1106071158,"fast":1104611902,"limit":1169777996,"fastLimit":1168637952}
        {"op":"average","size":0,"maxChars":0,"glyphs":0,"fast":0,"limit":0,"fastLimit":0}
        {"op":"average","size":0,"maxChars":1,"glyphs":0,"fast":0,"limit":0,"fastLimit":0}
        {"op":"average","size":0,"maxChars":22,"glyphs":0,"fast":0,"limit":0,"fastLimit":0}
        {"op":"average","size":0,"maxChars":200,"glyphs":0,"fast":0,"limit":0,"fastLimit":0}
        {"op":"average","size":3212836864,"maxChars":0,"glyphs":3205454889,"fast":3205454889,"limit":3205454889,"fastLimit":3205454889}
        {"op":"average","size":3212836864,"maxChars":1,"glyphs":3205454889,"fast":3205454889,"limit":3205454889,"fastLimit":3205454889}
        {"op":"average","size":3212836864,"maxChars":22,"glyphs":3205454889,"fast":3205454889,"limit":3242532536,"fastLimit":3242532536}
        {"op":"average","size":3212836864,"maxChars":200,"glyphs":3205454889,"fast":3205454889,"limit":3269459968,"fastLimit":3269459968}
        {"op":"wrap","text":"this is a rather long line that should be wrapped","maxWidth":1120403456,"size":1098907648,"isFast":true,"lines":["this is a","rather long","line that","should be","wrapped"]}
        {"op":"wrap","text":"this is a rather long line that should be wrapped","maxWidth":1120403456,"size":1098907648,"isFast":false,"lines":["this is a","rather long","line that","should be","wrapped"]}
        {"op":"wrap","text":"this is a rather long line that should be wrapped","maxWidth":1109524480,"size":1095761920,"isFast":false,"lines":["this is","a","rather","long","line","that","should","be","wrapped"]}
        {"op":"wrap","text":"this is a rather long line that should be wrapped","maxWidth":0,"size":1098907648,"isFast":true,"lines":["this","is","a","rather","long","line","that","should","be","wrapped"]}
        {"op":"wrap","text":"this is a rather long line that should be wrapped","maxWidth":1148846080,"size":1101004800,"isFast":false,"lines":["this is a rather long line that should be wrapped"]}
        {"op":"wrap","text":"short","maxWidth":1120403456,"size":1098907648,"isFast":true,"lines":["short"]}
        {"op":"wrap","text":"short","maxWidth":1120403456,"size":1098907648,"isFast":false,"lines":["short"]}
        {"op":"wrap","text":"short","maxWidth":1109524480,"size":1095761920,"isFast":false,"lines":["short"]}
        {"op":"wrap","text":"short","maxWidth":0,"size":1098907648,"isFast":true,"lines":["short"]}
        {"op":"wrap","text":"short","maxWidth":1148846080,"size":1101004800,"isFast":false,"lines":["short"]}
        {"op":"wrap","text":"","maxWidth":1120403456,"size":1098907648,"isFast":true,"lines":[""]}
        {"op":"wrap","text":"","maxWidth":1120403456,"size":1098907648,"isFast":false,"lines":[""]}
        {"op":"wrap","text":"","maxWidth":1109524480,"size":1095761920,"isFast":false,"lines":[""]}
        {"op":"wrap","text":"","maxWidth":0,"size":1098907648,"isFast":true,"lines":[""]}
        {"op":"wrap","text":"","maxWidth":1148846080,"size":1101004800,"isFast":false,"lines":[""]}
        {"op":"wrap","text":"   ","maxWidth":1120403456,"size":1098907648,"isFast":true,"lines":["   "]}
        {"op":"wrap","text":"   ","maxWidth":1120403456,"size":1098907648,"isFast":false,"lines":["   "]}
        {"op":"wrap","text":"   ","maxWidth":1109524480,"size":1095761920,"isFast":false,"lines":["   "]}
        {"op":"wrap","text":"   ","maxWidth":0,"size":1098907648,"isFast":true,"lines":[]}
        {"op":"wrap","text":"   ","maxWidth":1148846080,"size":1101004800,"isFast":false,"lines":["   "]}
        {"op":"wrap","text":"unbreakableunbreakableunbreakable","maxWidth":1120403456,"size":1098907648,"isFast":true,"lines":["unbreakableunbreakableunbreakable"]}
        {"op":"wrap","text":"unbreakableunbreakableunbreakable","maxWidth":1120403456,"size":1098907648,"isFast":false,"lines":["unbreakableunbreakableunbreakable"]}
        {"op":"wrap","text":"unbreakableunbreakableunbreakable","maxWidth":1109524480,"size":1095761920,"isFast":false,"lines":["unbreakableunbreakableunbreakable"]}
        {"op":"wrap","text":"unbreakableunbreakableunbreakable","maxWidth":0,"size":1098907648,"isFast":true,"lines":["unbreakableunbreakableunbreakable"]}
        {"op":"wrap","text":"unbreakableunbreakableunbreakable","maxWidth":1148846080,"size":1101004800,"isFast":false,"lines":["unbreakableunbreakableunbreakable"]}
        {"op":"wrap","text":"word unbreakableunbreakableunbreakable word","maxWidth":1120403456,"size":1098907648,"isFast":true,"lines":["word","unbreakableunbreakableunbreakable","word"]}
        {"op":"wrap","text":"word unbreakableunbreakableunbreakable word","maxWidth":1120403456,"size":1098907648,"isFast":false,"lines":["word","unbreakableunbreakableunbreakable","word"]}
        {"op":"wrap","text":"word unbreakableunbreakableunbreakable word","maxWidth":1109524480,"size":1095761920,"isFast":false,"lines":["word","unbreakableunbreakableunbreakable","word"]}
        {"op":"wrap","text":"word unbreakableunbreakableunbreakable word","maxWidth":0,"size":1098907648,"isFast":true,"lines":["word","unbreakableunbreakableunbreakable","word"]}
        {"op":"wrap","text":"word unbreakableunbreakableunbreakable word","maxWidth":1148846080,"size":1101004800,"isFast":false,"lines":["word unbreakableunbreakableunbreakable word"]}
        {"op":"wrap","text":"a  b   c    d","maxWidth":1120403456,"size":1098907648,"isFast":true,"lines":["a  b   c    d"]}
        {"op":"wrap","text":"a  b   c    d","maxWidth":1120403456,"size":1098907648,"isFast":false,"lines":["a  b   c    d"]}
        {"op":"wrap","text":"a  b   c    d","maxWidth":1109524480,"size":1095761920,"isFast":false,"lines":["a b c","d"]}
        {"op":"wrap","text":"a  b   c    d","maxWidth":0,"size":1098907648,"isFast":true,"lines":["a","b","c","d"]}
        {"op":"wrap","text":"a  b   c    d","maxWidth":1148846080,"size":1101004800,"isFast":false,"lines":["a  b   c    d"]}
        {"op":"wrap","text":"\u8fd9\u662f \u4e00\u4e2a \u5f88\u957f \u7684 \u4e2d\u6587 \u6807\u7b7e \u9700\u8981 \u6362\u884c","maxWidth":1120403456,"size":1098907648,"isFast":true,"lines":["\u8fd9\u662f \u4e00\u4e2a","\u5f88\u957f \u7684 \u4e2d\u6587","\u6807\u7b7e \u9700\u8981","\u6362\u884c"]}
        {"op":"wrap","text":"\u8fd9\u662f \u4e00\u4e2a \u5f88\u957f \u7684 \u4e2d\u6587 \u6807\u7b7e \u9700\u8981 \u6362\u884c","maxWidth":1120403456,"size":1098907648,"isFast":false,"lines":["\u8fd9\u662f \u4e00\u4e2a","\u5f88\u957f \u7684 \u4e2d\u6587","\u6807\u7b7e \u9700\u8981","\u6362\u884c"]}
        {"op":"wrap","text":"\u8fd9\u662f \u4e00\u4e2a \u5f88\u957f \u7684 \u4e2d\u6587 \u6807\u7b7e \u9700\u8981 \u6362\u884c","maxWidth":1109524480,"size":1095761920,"isFast":false,"lines":["\u8fd9\u662f","\u4e00\u4e2a","\u5f88\u957f","\u7684","\u4e2d\u6587","\u6807\u7b7e","\u9700\u8981","\u6362\u884c"]}
        {"op":"wrap","text":"\u8fd9\u662f \u4e00\u4e2a \u5f88\u957f \u7684 \u4e2d\u6587 \u6807\u7b7e \u9700\u8981 \u6362\u884c","maxWidth":0,"size":1098907648,"isFast":true,"lines":["\u8fd9\u662f","\u4e00\u4e2a","\u5f88\u957f","\u7684","\u4e2d\u6587","\u6807\u7b7e","\u9700\u8981","\u6362\u884c"]}
        {"op":"wrap","text":"\u8fd9\u662f \u4e00\u4e2a \u5f88\u957f \u7684 \u4e2d\u6587 \u6807\u7b7e \u9700\u8981 \u6362\u884c","maxWidth":1148846080,"size":1101004800,"isFast":false,"lines":["\u8fd9\u662f \u4e00\u4e2a \u5f88\u957f \u7684 \u4e2d\u6587 \u6807\u7b7e \u9700\u8981 \u6362\u884c"]}
        {"op":"wrap","text":"\ud83d\ude42 \ud83d\ude80 emoji words \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 that wrap \ud83c\udde8\ud83c\uddf3 too","maxWidth":1120403456,"size":1098907648,"isFast":true,"lines":["\ud83d\ude42 \ud83d\ude80 emoji","words \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66","that wrap \ud83c\udde8\ud83c\uddf3","too"]}
        {"op":"wrap","text":"\ud83d\ude42 \ud83d\ude80 emoji words \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 that wrap \ud83c\udde8\ud83c\uddf3 too","maxWidth":1120403456,"size":1098907648,"isFast":false,"lines":["\ud83d\ude42 \ud83d\ude80 emoji","words \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66","that wrap \ud83c\udde8\ud83c\uddf3","too"]}
        {"op":"wrap","text":"\ud83d\ude42 \ud83d\ude80 emoji words \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 that wrap \ud83c\udde8\ud83c\uddf3 too","maxWidth":1109524480,"size":1095761920,"isFast":false,"lines":["\ud83d\ude42 \ud83d\ude80","emoji","words","\ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66","that","wrap","\ud83c\udde8\ud83c\uddf3 too"]}
        {"op":"wrap","text":"\ud83d\ude42 \ud83d\ude80 emoji words \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 that wrap \ud83c\udde8\ud83c\uddf3 too","maxWidth":0,"size":1098907648,"isFast":true,"lines":["\ud83d\ude42","\ud83d\ude80","emoji","words","\ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66","that","wrap","\ud83c\udde8\ud83c\uddf3","too"]}
        {"op":"wrap","text":"\ud83d\ude42 \ud83d\ude80 emoji words \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 that wrap \ud83c\udde8\ud83c\uddf3 too","maxWidth":1148846080,"size":1101004800,"isFast":false,"lines":["\ud83d\ude42 \ud83d\ude80 emoji words \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 that wrap \ud83c\udde8\ud83c\uddf3 too"]}
        {"op":"wrap","text":"tab\u0009separated\u0009words wrap here","maxWidth":1120403456,"size":1098907648,"isFast":true,"lines":["tab","separated","words wrap","here"]}
        {"op":"wrap","text":"tab\u0009separated\u0009words wrap here","maxWidth":1120403456,"size":1098907648,"isFast":false,"lines":["tab","separated","words wrap","here"]}
        {"op":"wrap","text":"tab\u0009separated\u0009words wrap here","maxWidth":1109524480,"size":1095761920,"isFast":false,"lines":["tab","separated","words","wrap","here"]}
        {"op":"wrap","text":"tab\u0009separated\u0009words wrap here","maxWidth":0,"size":1098907648,"isFast":true,"lines":["tab","separated","words","wrap","here"]}
        {"op":"wrap","text":"tab\u0009separated\u0009words wrap here","maxWidth":1148846080,"size":1101004800,"isFast":false,"lines":["tab\u0009separated\u0009words wrap here"]}
        {"op":"wrap","text":"no\u00a0break space\u3000wide space","maxWidth":1120403456,"size":1098907648,"isFast":true,"lines":["no break","space wide","space"]}
        {"op":"wrap","text":"no\u00a0break space\u3000wide space","maxWidth":1120403456,"size":1098907648,"isFast":false,"lines":["no break","space wide","space"]}
        {"op":"wrap","text":"no\u00a0break space\u3000wide space","maxWidth":1109524480,"size":1095761920,"isFast":false,"lines":["no","break","space","wide","space"]}
        {"op":"wrap","text":"no\u00a0break space\u3000wide space","maxWidth":0,"size":1098907648,"isFast":true,"lines":["no","break","space","wide","space"]}
        {"op":"wrap","text":"no\u00a0break space\u3000wide space","maxWidth":1148846080,"size":1101004800,"isFast":false,"lines":["no\u00a0break space\u3000wide space"]}
        {"op":"wrap","text":"\u00dcberpr\u00fcfung der Gr\u00f6\u00dfen\u00e4nderung f\u00fcr Stra\u00dfen","maxWidth":1120403456,"size":1098907648,"isFast":true,"lines":["\u00dcberpr\u00fcfung","der","Gr\u00f6\u00dfen\u00e4nderung","f\u00fcr Stra\u00dfen"]}
        {"op":"wrap","text":"\u00dcberpr\u00fcfung der Gr\u00f6\u00dfen\u00e4nderung f\u00fcr Stra\u00dfen","maxWidth":1120403456,"size":1098907648,"isFast":false,"lines":["\u00dcberpr\u00fcfung","der","Gr\u00f6\u00dfen\u00e4nderung","f\u00fcr Stra\u00dfen"]}
        {"op":"wrap","text":"\u00dcberpr\u00fcfung der Gr\u00f6\u00dfen\u00e4nderung f\u00fcr Stra\u00dfen","maxWidth":1109524480,"size":1095761920,"isFast":false,"lines":["\u00dcberpr\u00fcfung","der","Gr\u00f6\u00dfen\u00e4nderung","f\u00fcr","Stra\u00dfen"]}
        {"op":"wrap","text":"\u00dcberpr\u00fcfung der Gr\u00f6\u00dfen\u00e4nderung f\u00fcr Stra\u00dfen","maxWidth":0,"size":1098907648,"isFast":true,"lines":["\u00dcberpr\u00fcfung","der","Gr\u00f6\u00dfen\u00e4nderung","f\u00fcr","Stra\u00dfen"]}
        {"op":"wrap","text":"\u00dcberpr\u00fcfung der Gr\u00f6\u00dfen\u00e4nderung f\u00fcr Stra\u00dfen","maxWidth":1148846080,"size":1101004800,"isFast":false,"lines":["\u00dcberpr\u00fcfung der Gr\u00f6\u00dfen\u00e4nderung f\u00fcr Stra\u00dfen"]}
        {"op":"wrap","text":"a\u200bb zero width space is not white space","maxWidth":1120403456,"size":1098907648,"isFast":true,"lines":["a\u200bb zero","width space","is not white","space"]}
        {"op":"wrap","text":"a\u200bb zero width space is not white space","maxWidth":1120403456,"size":1098907648,"isFast":false,"lines":["a\u200bb zero","width space","is not white","space"]}
        {"op":"wrap","text":"a\u200bb zero width space is not white space","maxWidth":1109524480,"size":1095761920,"isFast":false,"lines":["a\u200bb","zero","width","space","is not","white","space"]}
        {"op":"wrap","text":"a\u200bb zero width space is not white space","maxWidth":0,"size":1098907648,"isFast":true,"lines":["a\u200bb","zero","width","space","is","not","white","space"]}
        {"op":"wrap","text":"a\u200bb zero width space is not white space","maxWidth":1148846080,"size":1101004800,"isFast":false,"lines":["a\u200bb zero width space is not white space"]}
        {"op":"split","text":"","lines":[""]}
        {"op":"split","text":"a","lines":["a"]}
        {"op":"split","text":"a<br/>b","lines":["a","b"]}
        {"op":"split","text":"a<br>b","lines":["a","b"]}
        {"op":"split","text":"a<br />b","lines":["a<br />b"]}
        {"op":"split","text":"a<BR>b","lines":["a<BR>b"]}
        {"op":"split","text":"a\\nb","lines":["a","b"]}
        {"op":"split","text":"  hello  \u000a  world  ","lines":["hello","world"]}
        {"op":"split","text":"a\u000d\u000ab","lines":["a","b"]}
        {"op":"split","text":"\u000a","lines":["",""]}
        {"op":"split","text":"a\u000a\u000ab","lines":["a","","b"]}
        {"op":"split","text":"\u3000x\u00a0","lines":["x"]}
        {"op":"split","text":"a<br>\u0301b","lines":["a","\u0301b"]}
        {"op":"split","text":"<br><br/>","lines":["","",""]}
        {"op":"split","text":"<b<br>r>","lines":["<b","r>"]}
        {"op":"split","text":"a\\\\nb","lines":["a\\","b"]}
        {"op":"split","text":"$$x^2$$","lines":["x\u00b2"]}
        {"op":"split","text":"$$","lines":["$$"]}
        {"op":"split","text":"$$$$","lines":[""]}
        {"op":"split","text":"$$$","lines":["$$$"]}
        {"op":"split","text":"a $$x","lines":["a $$x"]}
        {"op":"split","text":"a $$x$$ b $$y_1$$ c","lines":["a x b y\u2081 c"]}
        {"op":"split","text":"$$x$$$$y$$","lines":["xy"]}
        {"op":"split","text":"$$x^2$$ and $$open","lines":["x\u00b2 and $$open"]}
        {"op":"split","text":"$$\\sqrt{x+3}$$","lines":["\u221a(x+3)"]}
        {"op":"split","text":"$$\\frac{1}{2}$$","lines":["(1)/(2)"]}
        {"op":"split","text":"$$\\overbrace{a+b+c}^{\\text{note}}$$","lines":["a+b+c^(note)"]}
        {"op":"split","text":"$$\\pi r^2$$","lines":["\u03c0 r\u00b2"]}
        {"op":"split","text":"$$\\alpha\\beta\\gamma\\delta\\lambda\\mu\\sigma\\theta$$","lines":["\u03b1\u03b2\u03b3\u03b4\u03bb\u03bc\u03c3\u03b8"]}
        {"op":"split","text":"$$\\cos x + \\sin y - \\tan z$$","lines":["cos x + sin y - tan z"]}
        {"op":"split","text":"$$\\log a \\ln b \\exp c$$","lines":["log a ln b exp c"]}
        {"op":"split","text":"$$\\left( a \\cdot b \\right)$$","lines":["( a b )"]}
        {"op":"split","text":"$$\\begin{bmatrix} a & b \\\\ c & d \\end{bmatrix}$$","lines":["[ a b ; c d ]"]}
        {"op":"split","text":"$$\\begin{cases} a \\end{cases}$$","lines":["a"]}
        {"op":"split","text":"$$x^{10}_{-3}$$","lines":["x\u00b9\u2070\u208b\u2083"]}
        {"op":"split","text":"$$x^{a+1}$$","lines":["x^(a+1)"]}
        {"op":"split","text":"$$x_{ij}$$","lines":["x_(ij)"]}
        {"op":"split","text":"$$x^$$","lines":["x^()"]}
        {"op":"split","text":"$$x_$$","lines":["x_()"]}
        {"op":"split","text":"$$x^{}$$","lines":["x^()"]}
        {"op":"split","text":"$$x^{ }$$","lines":["x^()"]}
        {"op":"split","text":"$$x^{y^{2}}$$","lines":["x^(y\u00b2)"]}
        {"op":"split","text":"$$x^{y^{z^{w}}}$$","lines":["x^(y\u207dz\u207dw)))"]}
        {"op":"split","text":"$$x^{\\frac{a}{b}}$$","lines":["x^((a)/(b))"]}
        {"op":"split","text":"$$x^\\alpha$$","lines":["x^(\\)alpha"]}
        {"op":"split","text":"$$x^\u00e9$$","lines":["x^(\u00e9)"]}
        {"op":"split","text":"$$^^a$$","lines":["^(^())a"]}
        {"op":"split","text":"$$x_^2$$","lines":["x_(^())2"]}
        {"op":"split","text":"$$x^}$$","lines":["x^()"]}
        {"op":"split","text":"$$\\frac{1}$$","lines":["(1)/()"]}
        {"op":"split","text":"$$\\frac$$","lines":["()/()"]}
        {"op":"split","text":"$$\\frac 1 2$$","lines":["()/()1 2"]}
        {"op":"split","text":"$$\\sqrt x$$","lines":["x"]}
        {"op":"split","text":"$$\\sqrt   {x}$$","lines":["\u221a(x)"]}
        {"op":"split","text":"$$\\sqrt{x$$","lines":["x"]}
        {"op":"split","text":"$$x^{a$$","lines":["x^()a"]}
        {"op":"split","text":"$$x^  {a}$$","lines":["x^() a"]}
        {"op":"split","text":"$$\\text{a  b}  c$$","lines":["a b c"]}
        {"op":"split","text":"$$\\unknown{x}$$","lines":["unknownx"]}
        {"op":"split","text":"$$\\{a\\}$$","lines":["\\a\\"]}
        {"op":"split","text":"$$\\$$","lines":["\\"]}
        {"op":"split","text":"$$\\ a$$","lines":["\\ a"]}
        {"op":"split","text":"$$a \\\\ b$$","lines":["a ; b"]}
        {"op":"split","text":"$$\\\\\\$$","lines":["; \\"]}
        {"op":"split","text":"$$}{$$","lines":[""]}
        {"op":"split","text":"$$a}b{c$$","lines":["abc"]}
        {"op":"split","text":"$$\\frac{\\sqrt{a}}{\\frac{b}{c^{2}}}$$","lines":["(\u221a(a))/((b)/(c\u00b2))"]}
        {"op":"split","text":"$$\\sqrt{\\text{a}_{1}}$$","lines":["\u221a(a\u2081)"]}
        {"op":"split","text":"$$x^{(1+2)=3}$$","lines":["x\u207d\u00b9\u207a\u00b2\u207e\u207c\u00b3"]}
        {"op":"split","text":"$$x_{0123456789+-=()}$$","lines":["x\u2080\u2081\u2082\u2083\u2084\u2085\u2086\u2087\u2088\u2089\u208a\u208b\u208c\u208d\u208e"]}
        {"op":"split","text":"$$x^{0123456789+-=()}$$","lines":["x\u2070\u00b9\u00b2\u00b3\u2074\u2075\u2076\u2077\u2078\u2079\u207a\u207b\u207c\u207d\u207e"]}
        {"op":"split","text":"$$a\u000ab$$","lines":["a b"]}
        {"op":"split","text":"$$a<br>b$$","lines":["a","b"]}
        {"op":"split","text":"$$a\\nb$$","lines":["anb"]}
        {"op":"split","text":"$$\\begin{matrix$$","lines":["matrix"]}
        {"op":"split","text":"$$\u4e2d^{\u6587}$$","lines":["\u4e2d^(\u6587)"]}
        {"op":"split","text":"$$x^{1}\u0301$$","lines":["x\u00b9\u0301"]}
        {"op":"split","text":"$$ $$","lines":[""]}
        {"op":"split","text":"a$$ $$b","lines":["ab"]}
        {"op":"split","text":"$$\\text{\\begin}{x}$$","lines":["x"]}
        {"op":"split","text":"$$\\begin {pmatrix}1\\end {pmatrix}$$","lines":["[1]"]}
        {"op":"split","text":"$$\\frac{a}  {b}$$","lines":["(a)/(b)"]}
        {"op":"split","text":"$$\\sqrt{}$$","lines":["\u221a()"]}
        {"op":"split","text":"$$\\overbrace x$$","lines":["x"]}
        {"op":"split","text":"$$e\\u0301$$","lines":["eu0301"]}
        {"op":"label","text":"","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"lines":[""],"width":0,"height":1103101952}
        {"op":"labelAtSize","text":"","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"wrap":false,"lines":[""],"width":0,"height":1097859072}
        {"op":"label","text":"","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"lines":[""],"width":0,"height":1103101952}
        {"op":"labelAtSize","text":"","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"wrap":false,"lines":[""],"width":0,"height":1103101952}
        {"op":"label","text":"","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"lines":[""],"width":0,"height":1101004800}
        {"op":"labelAtWidth","text":"","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":1119092736,"lines":[""],"width":0,"height":1099694080}
        {"op":"labelAtWidth","text":"","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":3231711232,"lines":[""],"width":0,"height":1099694080}
        {"op":"label","text":"","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"lines":[""],"width":0,"height":1102803108}
        {"op":"labelAtSize","text":"","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"wrap":true,"lines":[""],"width":0,"height":1102803108}
        {"op":"label","text":"","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"lines":[""],"width":0,"height":1102803108}
        {"op":"labelAtSize","text":"","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"wrap":false,"lines":[""],"width":0,"height":1102803108}
        {"op":"label","text":"Hello world","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"lines":["Hello world"],"width":1121552365,"height":1103101952}
        {"op":"labelAtSize","text":"Hello world","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"wrap":false,"lines":["Hello world"],"width":1116206323,"height":1097859072}
        {"op":"label","text":"Hello world","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"lines":["Hello world"],"width":1120214712,"height":1103101952}
        {"op":"labelAtSize","text":"Hello world","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"wrap":false,"lines":["Hello world"],"width":1120214712,"height":1103101952}
        {"op":"label","text":"Hello world","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"lines":["Hello world"],"width":1121552365,"height":1101004800}
        {"op":"labelAtWidth","text":"Hello world","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":1119092736,"lines":["Hello world"],"width":1119770351,"height":1099694080}
        {"op":"labelAtWidth","text":"Hello world","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":3231711232,"lines":["Hello","world"],"width":1110247734,"height":1108082688}
        {"op":"label","text":"Hello world","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"lines":["Hello world"],"width":1125174086,"height":1102803108}
        {"op":"labelAtSize","text":"Hello world","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"wrap":true,"lines":["Hello world"],"width":1125174086,"height":1102803108}
        {"op":"label","text":"Hello world","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"lines":["Hello","world"],"width":1114541916,"height":1111191716}
        {"op":"labelAtSize","text":"Hello world","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"wrap":false,"lines":["Hello world"],"width":1124283711,"height":1102803108}
        {"op":"label","text":"iiiiiiiiiiiiiiii","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"lines":["iiiiiiiiiiiiiiii"],"width":1126052943,"height":1103101952}
        {"op":"labelAtSize","text":"iiiiiiiiiiiiiiii","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"wrap":false,"lines":["iiiiiiiiiiiiiiii"],"width":1120256354,"height":1097859072}
        {"op":"label","text":"iiiiiiiiiiiiiiii","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"lines":["iiiiiiiiiiiiiiii"],"width":1125080105,"height":1103101952}
        {"op":"labelAtSize","text":"iiiiiiiiiiiiiiii","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"wrap":false,"lines":["iiiiiiiiiiiiiiii"],"width":1125080105,"height":1103101952}
        {"op":"label","text":"iiiiiiiiiiiiiiii","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"lines":["iiiiiiiiiiiiiiii"],"width":1126052943,"height":1101004800}
        {"op":"labelAtWidth","text":"iiiiiiiiiiiiiiii","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":1119092736,"lines":["iiiiiiiiiiiiiiii"],"width":1124756933,"height":1099694080}
        {"op":"labelAtWidth","text":"iiiiiiiiiiiiiiii","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":3231711232,"lines":["iiiiiiiiiiiiiiii"],"width":1124756933,"height":1099694080}
        {"op":"label","text":"iiiiiiiiiiiiiiii","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"lines":["iiiiiiiiiiiiiiii"],"width":1129487369,"height":1102803108}
        {"op":"labelAtSize","text":"iiiiiiiiiiiiiiii","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"wrap":true,"lines":["iiiiiiiiiiiiiiii"],"width":1129487369,"height":1102803108}
        {"op":"label","text":"iiiiiiiiiiiiiiii","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"lines":["iiiiiiiiiiiiiiii"],"width":1128192278,"height":1102803108}
        {"op":"labelAtSize","text":"iiiiiiiiiiiiiiii","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"wrap":false,"lines":["iiiiiiiiiiiiiiii"],"width":1128192278,"height":1102803108}
        {"op":"label","text":"lll","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"lines":["lll"],"width":1106071158,"height":1103101952}
        {"op":"labelAtSize","text":"lll","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"wrap":false,"lines":["lll"],"width":1100239114,"height":1097859072}
        {"op":"label","text":"lll","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"lines":["lll"],"width":1104611902,"height":1103101952}
        {"op":"labelAtSize","text":"lll","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"wrap":false,"lines":["lll"],"width":1104611902,"height":1103101952}
        {"op":"label","text":"lll","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"lines":["lll"],"width":1106071158,"height":1101004800}
        {"op":"labelAtWidth","text":"lll","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":1119092736,"lines":["lll"],"width":1104127144,"height":1099694080}
        {"op":"labelAtWidth","text":"lll","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":3231711232,"lines":["lll"],"width":1104127144,"height":1099694080}
        {"op":"label","text":"lll","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"lines":["lll"],"width":1109259527,"height":1102803108}
        {"op":"labelAtSize","text":"lll","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"wrap":true,"lines":["lll"],"width":1109259527,"height":1102803108}
        {"op":"label","text":"lll","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"lines":["lll"],"width":1108288208,"height":1102803108}
        {"op":"labelAtSize","text":"lll","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"wrap":false,"lines":["lll"],"width":1108288208,"height":1102803108}
        {"op":"label","text":"Hello World this label is long enough to wrap at the default width","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"lines":["Hello World this label is","long enough to wrap at","the default width"],"width":1131884987,"height":1116733440}
        {"op":"labelAtSize","text":"Hello World this label is long enough to wrap at the default width","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"wrap":false,"lines":["Hello World this label is long enough to wrap at the default width"],"width":1137438573,"height":1097859072}
        {"op":"label","text":"Hello World this label is long enough to wrap at the default width","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"lines":["Hello World this label is","long enough to wrap at","the default width"],"width":1130364928,"height":1116733440}
        {"op":"labelAtSize","text":"Hello World this label is long enough to wrap at the default width","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"wrap":false,"lines":["Hello World this label is long enough to wrap at the default width"],"width":1142150922,"height":1103101952}
        {"op":"label","text":"Hello World this label is long enough to wrap at the default width","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"lines":["Hello World this label is long enough to wrap at","the default width"],"width":1139625590,"height":1109393408}
        {"op":"labelAtWidth","text":"Hello World this label is long enough to wrap at the default width","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":1119092736,"lines":["Hello World","this label is","long enough","to wrap at","the default","width"],"width":1122038368,"height":1121058816}
        {"op":"labelAtWidth","text":"Hello World this label is long enough to wrap at the default width","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":3231711232,"lines":["Hello","World","this","label","is","long","enough","to","wrap","at","the","default","width"],"width":1114783769,"height":1130594304}
        {"op":"label","text":"Hello World this label is long enough to wrap at the default width","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"lines":["Hello World","this label is","long enough","to wrap at the","default width"],"width":1127762056,"height":1122651341}
        {"op":"labelAtSize","text":"Hello World this label is long enough to wrap at the default width","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"wrap":true,"lines":["Hello World","this label is","long enough","to wrap at the","default width"],"width":1127762056,"height":1122651341}
        {"op":"label","text":"Hello World this label is long enough to wrap at the default width","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"lines":["Hello","World","this","label","is","long","enough","to","wrap","at","the","default","width"],"width":1118240243,"height":1134054277}
        {"op":"labelAtSize","text":"Hello World this label is long enough to wrap at the default width","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"wrap":false,"lines":["Hello World this label is long enough to wrap at the default width"],"width":1145360351,"height":1102803108}
        {"op":"label","text":"a<br/>b\\nc","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"lines":["a","b","c"],"width":1092780032,"height":1116733440}
        {"op":"labelAtSize","text":"a<br/>b\\nc","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"wrap":false,"lines":["a","b","c"],"width":1087053824,"height":1110704128}
        {"op":"label","text":"a<br/>b\\nc","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"lines":["a","b","c"],"width":1092247093,"height":1116733440}
        {"op":"labelAtSize","text":"a<br/>b\\nc","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"wrap":false,"lines":["a","b","c"],"width":1092247093,"height":1116733440}
        {"op":"label","text":"a<br/>b\\nc","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"lines":["a","b","c"],"width":1092780032,"height":1114636288}
        {"op":"labelAtWidth","text":"a<br/>b\\nc","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":1119092736,"lines":["a","b","c"],"width":1091448832,"height":1112670208}
        {"op":"labelAtWidth","text":"a<br/>b\\nc","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":3231711232,"lines":["a","b","c"],"width":1091448832,"height":1112670208}
        {"op":"label","text":"a<br/>b\\nc","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"lines":["a","b","c"],"width":1096307711,"height":1116509307}
        {"op":"labelAtSize","text":"a<br/>b\\nc","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"wrap":true,"lines":["a","b","c"],"width":1096307711,"height":1116509307}
        {"op":"label","text":"a<br/>b\\nc","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"lines":["a","b","c"],"width":1095598236,"height":1116509307}
        {"op":"labelAtSize","text":"a<br/>b\\nc","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"wrap":false,"lines":["a","b","c"],"width":1095598236,"height":1116509307}
        {"op":"label","text":"$$\\frac{1}{2}$$ of the total amount that is available","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"lines":["(1)/(2) of the total amount","that is available"],"width":1132821539,"height":1111490560}
        {"op":"labelAtSize","text":"$$\\frac{1}{2}$$ of the total amount that is available","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"wrap":false,"lines":["(1)/(2) of the total amount that is available"],"width":1133186041,"height":1097859072}
        {"op":"label","text":"$$\\frac{1}{2}$$ of the total amount that is available","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"lines":["(1)/(2) of the total amount","that is available"],"width":1131539333,"height":1111490560}
        {"op":"labelAtSize","text":"$$\\frac{1}{2}$$ of the total amount that is available","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"wrap":false,"lines":["(1)/(2) of the total amount that is available"],"width":1137285530,"height":1103101952}
        {"op":"label","text":"$$\\frac{1}{2}$$ of the total amount that is available","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"lines":["(1)/(2) of the total amount that is available"],"width":1138653583,"height":1101004800}
        {"op":"labelAtWidth","text":"$$\\frac{1}{2}$$ of the total amount that is available","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":1119092736,"lines":["(1)/(2) of the","total","amount that","is available"],"width":1123172377,"height":1116471296}
        {"op":"labelAtWidth","text":"$$\\frac{1}{2}$$ of the total amount that is available","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":3231711232,"lines":["(1)/(2)","of","the","total","amount","that","is","available"],"width":1117502334,"height":1124859904}
        {"op":"label","text":"$$\\frac{1}{2}$$ of the total amount that is available","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"lines":["(1)/(2) of the","total amount","that is","available"],"width":1127762056,"height":1119580324}
        {"op":"labelAtSize","text":"$$\\frac{1}{2}$$ of the total amount that is available","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"wrap":true,"lines":["(1)/(2) of the","total amount","that is","available"],"width":1127762056,"height":1119580324}
        {"op":"label","text":"$$\\frac{1}{2}$$ of the total amount that is available","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"lines":["(1)/(2)","of","the","total","amount","that","is","available"],"width":1121367097,"height":1127968932}
        {"op":"labelAtSize","text":"$$\\frac{1}{2}$$ of the total amount that is available","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"wrap":false,"lines":["(1)/(2) of the total amount that is available"],"width":1141256355,"height":1102803108}
        {"op":"label","text":"\u00e9 accented wrapped label \u00fcber alles und mehr","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"lines":["\u00e9 accented wrapped label","\u00fcber alles und mehr"],"width":1131236982,"height":1111490560}
        {"op":"labelAtSize","text":"\u00e9 accented wrapped label \u00fcber alles und mehr","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"wrap":false,"lines":["\u00e9 accented wrapped label \u00fcber alles und mehr"],"width":1132983539,"height":1097859072}
        {"op":"label","text":"\u00e9 accented wrapped label \u00fcber alles und mehr","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"lines":["\u00e9 accented wrapped","label \u00fcber alles und","mehr"],"width":1127428915,"height":1116733440}
        {"op":"labelAtSize","text":"\u00e9 accented wrapped label \u00fcber alles und mehr","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"wrap":false,"lines":["\u00e9 accented wrapped label \u00fcber alles und mehr"],"width":1136991928,"height":1103101952}
        {"op":"label","text":"\u00e9 accented wrapped label \u00fcber alles und mehr","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"lines":["\u00e9 accented wrapped label \u00fcber alles und mehr"],"width":1138329581,"height":1101004800}
        {"op":"labelAtWidth","text":"\u00e9 accented wrapped label \u00fcber alles und mehr","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":1119092736,"lines":["\u00e9 accented","wrapped","label \u00fcber","alles und","mehr"],"width":1118636342,"height":1118765056}
        {"op":"labelAtWidth","text":"\u00e9 accented wrapped label \u00fcber alles und mehr","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":3231711232,"lines":["\u00e9","accented","wrapped","label","\u00fcber","alles","und","mehr"],"width":1116368325,"height":1124859904}
        {"op":"label","text":"\u00e9 accented wrapped label \u00fcber alles und mehr","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"lines":["\u00e9 accented","wrapped label","\u00fcber alles und","mehr"],"width":1127762056,"height":1119580324}
        {"op":"labelAtSize","text":"\u00e9 accented wrapped label \u00fcber alles und mehr","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"wrap":true,"lines":["\u00e9 accented","wrapped label","\u00fcber alles und","mehr"],"width":1127762056,"height":1119580324}
        {"op":"label","text":"\u00e9 accented wrapped label \u00fcber alles und mehr","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"lines":["\u00e9","accented","wrapped","label","\u00fcber","alles","und","mehr"],"width":1119803670,"height":1127968932}
        {"op":"labelAtSize","text":"\u00e9 accented wrapped label \u00fcber alles und mehr","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"wrap":false,"lines":["\u00e9 accented wrapped label \u00fcber alles und mehr"],"width":1141060927,"height":1102803108}
        {"op":"label","text":"\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c \u7b2c\u4e8c \u90e8\u5206","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"lines":["\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c","\u7b2c\u4e8c \u90e8\u5206"],"width":1131413504,"height":1111490560}
        {"op":"labelAtSize","text":"\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c \u7b2c\u4e8c \u90e8\u5206","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"wrap":false,"lines":["\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c \u7b2c\u4e8c \u90e8\u5206"],"width":1128553344,"height":1097859072}
        {"op":"label","text":"\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c \u7b2c\u4e8c \u90e8\u5206","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"lines":["\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c","\u7b2c\u4e8c \u90e8\u5206"],"width":1131413504,"height":1111490560}
        {"op":"labelAtSize","text":"\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c \u7b2c\u4e8c \u90e8\u5206","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"wrap":false,"lines":["\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c \u7b2c\u4e8c \u90e8\u5206"],"width":1134368256,"height":1103101952}
        {"op":"label","text":"\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c \u7b2c\u4e8c \u90e8\u5206","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"lines":["\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c \u7b2c\u4e8c \u90e8\u5206"],"width":1134368256,"height":1101004800}
        {"op":"labelAtWidth","text":"\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c \u7b2c\u4e8c \u90e8\u5206","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":1119092736,"lines":["\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c","\u7b2c\u4e8c \u90e8\u5206"],"width":1129447424,"height":1108082688}
        {"op":"labelAtWidth","text":"\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c \u7b2c\u4e8c \u90e8\u5206","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":3231711232,"lines":["\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c","\u7b2c\u4e8c","\u90e8\u5206"],"width":1129447424,"height":1112670208}
        {"op":"label","text":"\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c \u7b2c\u4e8c \u90e8\u5206","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"lines":["\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c","\u7b2c\u4e8c \u90e8\u5206"],"width":1134542848,"height":1111191716}
        {"op":"labelAtSize","text":"\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c \u7b2c\u4e8c \u90e8\u5206","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"wrap":true,"lines":["\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c","\u7b2c\u4e8c \u90e8\u5206"],"width":1134542848,"height":1111191716}
        {"op":"label","text":"\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c \u7b2c\u4e8c \u90e8\u5206","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"lines":["\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c","\u7b2c\u4e8c","\u90e8\u5206"],"width":1134542848,"height":1116509307}
        {"op":"labelAtSize","text":"\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c \u7b2c\u4e8c \u90e8\u5206","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"wrap":false,"lines":["\u4e2d\u6587\u6807\u7b7e\u9700\u8981\u5f88\u957f\u7684\u6587\u5b57\u624d\u80fd\u6362\u884c \u7b2c\u4e8c \u90e8\u5206"],"width":1137778402,"height":1102803108}
        {"op":"label","text":"\ud83d\ude42 emoji \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 family \ud83c\udde8\ud83c\uddf3 flag 1\ufe0f\u20e3 keycap and more words","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"lines":["\ud83d\ude42 emoji \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 family \ud83c\udde8\ud83c\uddf3 flag","1\ufe0f\u20e3 keycap and more words"],"width":1133793546,"height":1111490560}
        {"op":"labelAtSize","text":"\ud83d\ude42 emoji \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 family \ud83c\udde8\ud83c\uddf3 flag 1\ufe0f\u20e3 keycap and more words","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"wrap":false,"lines":["\ud83d\ude42 emoji \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 family \ud83c\udde8\ud83c\uddf3 flag 1\ufe0f\u20e3 keycap and more words"],"width":1135413558,"height":1097859072}
        {"op":"label","text":"\ud83d\ude42 emoji \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 family \ud83c\udde8\ud83c\uddf3 flag 1\ufe0f\u20e3 keycap and more words","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"lines":["\ud83d\ude42 emoji \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 family \ud83c\udde8\ud83c\uddf3 flag","1\ufe0f\u20e3 keycap and more","words"],"width":1132881510,"height":1116733440}
        {"op":"labelAtSize","text":"\ud83d\ude42 emoji \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 family \ud83c\udde8\ud83c\uddf3 flag 1\ufe0f\u20e3 keycap and more words","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"wrap":false,"lines":["\ud83d\ude42 emoji \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 family \ud83c\udde8\ud83c\uddf3 flag 1\ufe0f\u20e3 keycap and more words"],"width":1140515144,"height":1103101952}
        {"op":"label","text":"\ud83d\ude42 emoji \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 family \ud83c\udde8\ud83c\uddf3 flag 1\ufe0f\u20e3 keycap and more words","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"lines":["\ud83d\ude42 emoji \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 family \ud83c\udde8\ud83c\uddf3 flag 1\ufe0f\u20e3 keycap and more","words"],"width":1140273595,"height":1109393408}
        {"op":"labelAtWidth","text":"\ud83d\ude42 emoji \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 family \ud83c\udde8\ud83c\uddf3 flag 1\ufe0f\u20e3 keycap and more words","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":1119092736,"lines":["\ud83d\ude42 emoji \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66","family \ud83c\udde8\ud83c\uddf3","flag 1\ufe0f\u20e3","keycap and","more words"],"width":1124189929,"height":1118765056}
        {"op":"labelAtWidth","text":"\ud83d\ude42 emoji \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 family \ud83c\udde8\ud83c\uddf3 flag 1\ufe0f\u20e3 keycap and more words","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":3231711232,"lines":["\ud83d\ude42","emoji","\ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66","family","\ud83c\udde8\ud83c\uddf3","flag","1\ufe0f\u20e3","keycap","and","more","words"],"width":1114783769,"height":1128300544}
        {"op":"label","text":"\ud83d\ude42 emoji \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 family \ud83c\udde8\ud83c\uddf3 flag 1\ufe0f\u20e3 keycap and more words","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"lines":["\ud83d\ude42 emoji \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66","family \ud83c\udde8\ud83c\uddf3 flag","1\ufe0f\u20e3 keycap and","more words"],"width":1128624712,"height":1119580324}
        {"op":"labelAtSize","text":"\ud83d\ude42 emoji \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 family \ud83c\udde8\ud83c\uddf3 flag 1\ufe0f\u20e3 keycap and more words","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"wrap":true,"lines":["\ud83d\ude42 emoji \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66","family \ud83c\udde8\ud83c\uddf3 flag","1\ufe0f\u20e3 keycap and","more words"],"width":1128624712,"height":1119580324}
        {"op":"label","text":"\ud83d\ude42 emoji \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 family \ud83c\udde8\ud83c\uddf3 flag 1\ufe0f\u20e3 keycap and more words","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"lines":["\ud83d\ude42","emoji","\ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66","family","\ud83c\udde8\ud83c\uddf3","flag","1\ufe0f\u20e3","keycap","and","more","words"],"width":1118240243,"height":1132518768}
        {"op":"labelAtSize","text":"\ud83d\ude42 emoji \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 family \ud83c\udde8\ud83c\uddf3 flag 1\ufe0f\u20e3 keycap and more words","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"wrap":false,"lines":["\ud83d\ude42 emoji \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67\u200d\ud83d\udc66 family \ud83c\udde8\ud83c\uddf3 flag 1\ufe0f\u20e3 keycap and more words"],"width":1143406067,"height":1102803108}
        {"op":"label","text":"WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"lines":["WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW"],"width":1141534080,"height":1103101952}
        {"op":"labelAtSize","text":"WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"wrap":false,"lines":["WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW"],"width":1135413472,"height":1097859072}
        {"op":"label","text":"WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"lines":["WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW"],"width":1141251769,"height":1103101952}
        {"op":"labelAtSize","text":"WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"wrap":false,"lines":["WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW"],"width":1141251769,"height":1103101952}
        {"op":"label","text":"WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"lines":["WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW"],"width":1141534080,"height":1101004800}
        {"op":"labelAtWidth","text":"WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":1119092736,"lines":["WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW"],"width":1139949472,"height":1099694080}
        {"op":"labelAtWidth","text":"WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":3231711232,"lines":["WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW"],"width":1139949472,"height":1099694080}
        {"op":"label","text":"WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"lines":["WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW"],"width":1144539180,"height":1102803108}
        {"op":"labelAtSize","text":"WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"wrap":true,"lines":["WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW"],"width":1144539180,"height":1102803108}
        {"op":"label","text":"WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"lines":["WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW"],"width":1144163353,"height":1102803108}
        {"op":"labelAtSize","text":"WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"wrap":false,"lines":["WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW"],"width":1144163353,"height":1102803108}
        {"op":"label","text":"  padded  ","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"lines":["padded"],"width":1114707968,"height":1103101952}
        {"op":"labelAtSize","text":"  padded  ","size":1092616192,"maxChars":22,"lineHeight":1069547520,"isFast":false,"wrap":false,"lines":["padded"],"width":1108782848,"height":1097859072}
        {"op":"label","text":"  padded  ","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"lines":["padded"],"width":1113763872,"height":1103101952}
        {"op":"labelAtSize","text":"  padded  ","size":1098907648,"maxChars":22,"lineHeight":1069547520,"isFast":true,"wrap":false,"lines":["padded"],"width":1113763872,"height":1103101952}
        {"op":"label","text":"  padded  ","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"lines":["padded"],"width":1114707968,"height":1101004800}
        {"op":"labelAtWidth","text":"  padded  ","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":1119092736,"lines":["padded"],"width":1112732928,"height":1099694080}
        {"op":"labelAtWidth","text":"  padded  ","size":1096810496,"maxChars":40,"lineHeight":1067450368,"isFast":false,"wrap":true,"maxWidth":3231711232,"lines":["padded"],"width":1112732928,"height":1099694080}
        {"op":"label","text":"  padded  ","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"lines":["padded"],"width":1117813344,"height":1102803108}
        {"op":"labelAtSize","text":"  padded  ","size":1101686374,"maxChars":12,"lineHeight":1066192077,"isFast":false,"wrap":true,"lines":["padded"],"width":1117813344,"height":1102803108}
        {"op":"label","text":"  padded  ","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"lines":["padded"],"width":1117184930,"height":1102803108}
        {"op":"labelAtSize","text":"  padded  ","size":1101686374,"maxChars":0,"lineHeight":1066192077,"isFast":true,"wrap":false,"lines":["padded"],"width":1117184930,"height":1102803108}
        """#
}
