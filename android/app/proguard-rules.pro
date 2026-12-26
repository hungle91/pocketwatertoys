# Room creates the generated database of WorkManager (part of the ad SDK) by
# reflection. R8 cuts the constructor and the release app then dies on launch.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
