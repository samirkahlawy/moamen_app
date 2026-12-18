# قواعد R8 لنسخة الإصدار.
# كل قاعدة هنا موجودة لسبب محدد، ومفيش قواعد زيادة.

# 1) كلاسات التطبيق: النظام بينشئها بالاسم من الـ manifest
#    (AppWidgetProvider و BroadcastReceiver بيتبعتوا بـ PendingIntent من AlarmManager).
#    إعادة تسميتهم بـ R8 بتكسر الودجت والوضع الصامت في الإصدار بس، مش في الديبج.
-keep class com.samirkahlawy.moamenplus.** { *; }

# 2) flutter_local_notifications بيحفظ إعدادات التنبيهات المجدولة في SharedPreferences
#    عن طريق Gson (reflection)، فلازم أسماء الكلاسات والحقول تفضل زي ما هي.
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keepattributes Signature
-keepattributes *Annotation*
