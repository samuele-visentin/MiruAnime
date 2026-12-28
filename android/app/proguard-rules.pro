# WorkManager, used by the video player, creates its Room database by reflection.
# R8 removes the constructor, and the app closes as soon as it starts.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
