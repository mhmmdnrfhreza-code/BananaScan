# Melindungi plugin flutter dasar
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class plugins.flutter.io.** { *; }

# Melindungi share_plus
-keep class dev.fluttercommunity.plus.share.** { *; }

# Melindungi image_picker
-keep class io.flutter.plugins.imagepicker.** { *; }

# Melindungi permission_handler
-keep class com.baseflow.permissionhandler.** { *; }

# Melindungi path_provider
-keep class io.flutter.plugins.pathprovider.** { *; }

# Melindungi gal (penyimpan galeri)
-keep class vigo.m.gal.** { *; }

# Jangan munculkan peringatan error saat build
-dontwarn io.flutter.**
-dontwarn dev.fluttercommunity.plus.share.**
-dontwarn io.flutter.plugins.imagepicker.**
-dontwarn com.baseflow.permissionhandler.**
-dontwarn vigo.m.gal.**
-ignorewarnings