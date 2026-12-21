# google_mlkit_text_recognition references the optional Chinese, Devanagari,
# Japanese and Korean recognisers. We only bundle Latin, so tell R8 the other
# classes are intentionally absent (otherwise minifyReleaseWithR8 fails).
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
