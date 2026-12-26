# Flutter native implementation and verification

The combined native Dart package and example gallery expose 133 distinct routes:
106 baseline core and motion entries, 12 separate liquid glass entries, and 15
advanced original controls. Glass uses FluidGlass 0.6.1 (Apache-2.0), while the
example uses file_selector 1.1.0 (BSD-3-Clause) for its actual native document picker.
See NOTICE and the original license texts distributed alongside the package.
The example lockfile was resolved and verified by Flutter 3.47.0/Dart 3.13.0.

## Independent native source evidence

The following evidence is pinned to the source commit that actually produced it;
a combined source revision is separately rebuilt and validated. Original native
recordings are not relabeled as results of a later commit.

| Source family | Actual source | Native workflow |
|---|---|---|
| Core accordion/checkbox | a28dafcfdf013d580189f100155bb2fe0783a054 | [51998515303](https://github.com/rsmp15/span/actions/runs/51998515303) |
| Core switch/slider/button/tabs/select | 05d6322bf5ef0d35bad50cb88ca010da3d60555e | [52002411310](https://github.com/rsmp15/span/actions/runs/52002411310) |
| Radio/popover/menu/dialog | 4b8b8fc35c15fa9afc55f9981c0dd3d0ec84146e | [52005388205](https://github.com/rsmp15/span/actions/runs/52005388205) |
| Root-centered native dialog and physical drag | 1cd9068501b4b053d69b6796bffc8339872be814 | [52015896201](https://github.com/rsmp15/span/actions/runs/52015896201) |
| Toast shelf and outward swipe | 608b8b386b8a5153fc5f23207138c89d982fda76 | [52007355884](https://github.com/rsmp15/span/actions/runs/52007355884) |
| beUI checkbox/cart/accordion | b09166f73a81557afee00d0e88283e6281fd31ed | [52007177282](https://github.com/rsmp15/span/actions/runs/52007177282) |
| beUI swipe/reorder/card | dc002bf71e4eb29d480bb39e81e5e4b0e3f8953d | [52011317315](https://github.com/rsmp15/span/actions/runs/52011317315) |
| beUI nine actual action controls | e2745ba472bbd007bbd2abf12b33b2f32b2ec318 | [52011024832](https://github.com/rsmp15/span/actions/runs/52011024832) |
| Advanced 15 controls, actual picker | c7d34cb5b29e38c8c4950bab05ed789392211970 | [52011293833](https://github.com/rsmp15/span/actions/runs/52011293833) |
| Glass all 12 actual Android plain states | 7325d052d5aacc8fddd6694e2569d80f95f0abf5 | [first two shards](https://github.com/rsmp15/span/actions/runs/52011198987), [segmented native](https://github.com/rsmp15/span/actions/runs/52013726539), [explicit renderer opt-out](https://github.com/rsmp15/span/actions/runs/52015358923) |
| First 133-route combined source, actual same APK physical UI proof | 058aa35bd1ae310e975cb6a30f1902db1f27eb3b | [exact build](https://github.com/rsmp15/span/actions/runs/52014904377), [same APK recapture](https://github.com/rsmp15/span/actions/runs/52016632311) |

The first combined source's native recapture uses actual native Android editable
search, list-row route taps, number stepper, beUI checkbox and accordion, and glass
buttons in light/dark, with actual before/after state assertions and genuine PNG/XML.
The build's resolved dependency lock SHA-256 is
`4f08c60af0493167cab29f084c6f5a0258d3cf64beb542fb90a1084215087634`.

Native optical shader support is conditional on the actual running renderer and
is tracked separately from plain mode. A screenshot, compilation, endpoint
match, or sparse raw emulator video is not proof of identical frame timing.
No fabricated, interpolated or time-normalized frames are used as evidence.

## Additional source-specific controls candidate

The four existing motion-radio, motion-switch, motion-range-slider and motion-tabs IDs use independent public MIT source-specific implementations from exact 6a21b5cd8b1f4ca085419741cdbd67ff294f18d8 ([actual eight native cases](https://github.com/rsmp15/span/actions/runs/52019350612)). Total registry remains 133. The independent source candidate is compared against actual native upstream in [52022503012](https://github.com/rsmp15/span/actions/runs/52022503012). Existing verified e532 source and original media remain separately pinned. This combined candidate is revalidated by exact package/gallery build and original actual gallery route interaction captures, rather than inheriting a later-source media claim.
