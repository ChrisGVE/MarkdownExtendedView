// GlyphAdvancesTests.swift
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

import XCTest

@testable import MarkdownExtendedViewMermaidNative

final class GlyphAdvancesTests: XCTestCase {

    /// Every character of the font as `code point:glyph:advance`, the first in
    /// hexadecimal, listed by asking `ttf-parser` for each code point of Unicode.
    private static let expectedGlyphs = """
        20:1:651 21:2:821 22:3:942 23:4:1716 24:5:1303 25:6:1946 26:7:1597 27:8:563 28:9:799
        29:10:799 2A:11:1024 2B:12:1716 2C:13:651 2D:14:739 2E:15:651 2F:16:690 30:17:1303
        31:18:1303 32:19:1303 33:20:1303 34:21:1303 35:22:1303 36:23:1303 37:24:1303 38:25:1303
        39:26:1303 3A:27:690 3B:28:690 3C:29:1716 3D:30:1716 3E:31:1716 3F:32:1087 40:33:2048
        41:34:1401 42:35:1405 43:36:1430 44:37:1577 45:38:1294 46:39:1178 47:40:1587 48:41:1540
        49:42:604 4A:43:604 4B:44:1343 4C:45:1141 4D:46:1767 4E:47:1532 4F:48:1612 50:49:1235
        51:50:1612 52:51:1423 53:52:1300 54:53:1251 55:54:1499 56:55:1401 57:56:2025 58:57:1403
        59:58:1251 5A:59:1403 5B:60:799 5C:61:690 5D:62:799 5E:63:1716 5F:64:1024 60:65:1024
        61:66:1255 62:67:1300 63:68:1126 64:69:1300 65:70:1260 66:71:721 67:72:1300 68:73:1298
        69:74:569 6A:75:569 6B:76:1186 6C:77:569 6D:78:1995 6E:79:1298 6F:80:1253 70:81:1300
        71:82:1300 72:83:842 73:84:1067 74:85:803 75:86:1298 76:87:1212 77:88:1675 78:89:1212
        79:90:1212 7A:91:1075 7B:92:1303 7C:93:690 7D:94:1303 7E:95:1716 A0:96:651 A1:97:821
        A2:98:1303 A3:99:1303 A4:100:1303 A5:101:1303 A6:102:690 A7:103:1024 A8:104:1024
        A9:105:2048 AA:106:965 AB:107:1253 AC:108:1716 AD:109:739 AE:110:2048 AF:111:1024
        B0:112:1024 B1:113:1716 B2:114:821 B3:115:821 B4:116:1024 B5:117:1303 B6:118:1303
        B7:119:651 B8:120:1024 B9:121:821 BA:122:965 BB:123:1253 BC:124:1985 BD:125:1985
        BE:126:1985 BF:127:1087 C0:128:1401 C1:129:1401 C2:130:1401 C3:131:1401 C4:132:1401
        C5:133:1401 C6:134:1995 C7:135:1430 C8:136:1294 C9:137:1294 CA:138:1294 CB:139:1294
        CC:140:604 CD:141:604 CE:142:604 CF:143:604 D0:144:1587 D1:145:1532 D2:146:1612 D3:147:1612
        D4:148:1612 D5:149:1612 D6:150:1612 D7:151:1716 D8:152:1612 D9:153:1499 DA:154:1499
        DB:155:1499 DC:156:1499 DD:157:1251 DE:158:1239 DF:159:1290 E0:160:1255 E1:161:1255
        E2:162:1255 E3:163:1255 E4:164:1255 E5:165:1255 E6:166:2011 E7:167:1126 E8:168:1260
        E9:169:1260 EA:170:1260 EB:171:1260 EC:172:569 ED:173:569 EE:174:569 EF:175:569 F0:176:1253
        F1:177:1298 F2:178:1253 F3:179:1253 F4:180:1253 F5:181:1253 F6:182:1253 F7:183:1716
        F8:184:1253 F9:185:1298 FA:186:1298 FB:187:1298 FC:188:1298 FD:189:1212 FE:190:1300
        FF:191:1212 2010:196:739 2011:197:739 2012:198:1303 2013:199:1024 2014:200:2048
        2015:201:2048 2016:202:1024 2017:203:1024 2018:204:651 2019:205:651 201A:206:651
        201B:207:651 201C:208:1061 201D:209:1061 201E:210:1061 201F:211:1061 2020:212:1024
        2021:213:1024 2022:214:1208 2023:215:1208 2024:216:685 2025:217:1367 2026:218:2048
        2027:219:651 2030:220:2748 2031:221:3554 2032:222:465 2033:223:765 2034:224:1065
        2035:225:465 2036:226:765 2037:227:1065 2038:228:694 2039:229:819 203A:230:819 2044:231:342
        20AC:233:1303 2122:234:2048 2190:235:1716 2191:236:1716 2192:237:1716 2193:238:1716
        21D0:239:1716 21D1:240:1716 21D2:241:1716 2212:242:1716 2260:243:1716 2264:244:1716
        2265:245:1716 25A0:246:1935 25CF:247:1787 FFFF:0:1229
        """

    private struct Glyph: Equatable {
        let index: UInt16
        let advance: UInt16
    }

    private func expected() throws -> [UInt32: Glyph] {
        var glyphs: [UInt32: Glyph] = [:]
        for entry in Self.expectedGlyphs.split(whereSeparator: \.isWhitespace) {
            let fields = entry.split(separator: ":")
            XCTAssertEqual(fields.count, 3)
            glyphs[try XCTUnwrap(UInt32(fields[0], radix: 16))] = Glyph(
                index: try XCTUnwrap(UInt16(fields[1])), advance: try XCTUnwrap(UInt16(fields[2]))
            )
        }
        return glyphs
    }

    /// Compares every code point of the first two planes, so characters the font
    /// lacks are covered too. The font maps nothing beyond the first.
    func testEveryCodePointMapsAsInTheRustRenderer() throws {
        let expected = try expected()
        XCTAssertEqual(expected.count, 243)
        let font = try GlyphAdvances(font: EmbeddedFont.bytes())
        XCTAssertEqual(font.unitsPerEm, 2048)
        for scalar in (0...UInt32(0x1FFFF)).lazy.compactMap(Unicode.Scalar.init) {
            let glyph = font.glyphIndex(of: scalar).flatMap { index in
                font.advance(ofGlyph: index).map { Glyph(index: index, advance: $0) }
            }
            if glyph != expected[scalar.value] {
                XCTFail("U+\(String(scalar.value, radix: 16)): \(String(describing: glyph))")
            }
        }
    }

    func testGlyphPastTheLastAdvanceRepeatsIt() throws {
        let font = try GlyphAdvances(font: EmbeddedFont.bytes())
        // The font has 258 glyphs and 254 advance widths.
        XCTAssertNotNil(font.advance(ofGlyph: 253))
        XCTAssertEqual(font.advance(ofGlyph: 257), font.advance(ofGlyph: 253))
        XCTAssertNil(font.advance(ofGlyph: 258))
    }

    // MARK: - Damaged fonts

    private func assertFails(
        _ font: [UInt8], with expected: FontError, file: StaticString = #filePath, line: UInt = #line
    ) {
        XCTAssertThrowsError(try GlyphAdvances(font: font), file: file, line: line) {
            XCTAssertEqual($0 as? FontError, expected, file: file, line: line)
        }
    }

    /// The font with the directory entry of `tag` replaced.
    private func font(renaming tag: String, to other: String) throws -> [UInt8] {
        var bytes = try EmbeddedFont.bytes()
        for start in stride(from: 12, to: 12 + 14 * 16, by: 16)
        where Array(bytes[start..<start + 4]) == Array(tag.utf8) {
            bytes.replaceSubrange(start..<start + 4, with: other.utf8)
        }
        return bytes
    }

    func testDamagedFontsAreTypedErrors() throws {
        assertFails([], with: .notTrueType)
        assertFails(Array("not a font at all".utf8), with: .notTrueType)
        for tag in ["head", "maxp", "hhea", "hmtx", "cmap"] {
            assertFails(try font(renaming: tag, to: "xxxx"), with: .missingTable(tag))
        }
    }

    /// A font cut short anywhere either still has its tables or fails cleanly.
    func testTruncatedFontsNeverCrash() throws {
        let bytes = try EmbeddedFont.bytes()
        for length in stride(from: 0, to: bytes.count, by: 97) {
            do {
                _ = try GlyphAdvances(font: Array(bytes.prefix(length)))
                XCTAssertGreaterThan(length, 17_444, "the character map starts there")
            } catch {
                XCTAssertTrue(error is FontError, "\(error)")
            }
        }
    }
}
