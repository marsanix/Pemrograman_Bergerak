/// Membentuk ID baris unik per perangkat untuk Supabase.
///
/// Data lokal memakai ID tetap (misalnya data contoh `c1`-`c4`). Bila ID yang
/// sama dari perangkat berbeda dikirim apa adanya, upsert akan mencoba
/// memperbarui baris milik `device_id` lain dan ditolak kebijakan RLS. Awalan
/// `device_id` membuat setiap perangkat memiliki salinan barisnya sendiri dan
/// referensi antartabel (`course_id`) tetap cocok.
String idSinkron(String deviceId, String localId) => '$deviceId:$localId';
