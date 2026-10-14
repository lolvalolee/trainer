import '../../domain/models/content_type.dart';
import '../services/content_type_api.dart';
import 'auth_repository.dart';

/// Джерело довідника типів контенту (`GET /api/content-type/`).
///
/// Довідник спільний для всього застосунку й майже не змінюється, тож
/// тримаємо його в памʼяті: один раз тягнемо з сервера ([load]) і далі
/// віддаємо по назві ([idByName]). Це прибирає повторні запити з екранів, які
/// привʼязують щось до обʼєкта (напр. коментар до тренування).
///
/// Сам не зберігає токен — бере його з [AuthRepository].
class ContentTypeRepository {
  ContentTypeRepository({
    required ContentTypeApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final ContentTypeApi _api;
  final AuthRepository _auth;

  /// Завантажений довідник. Порожній, поки [load] не виконався.
  List<ContentType> _types = const [];

  /// Останній завантажений довідник (лише для читання).
  List<ContentType> get all => List.unmodifiable(_types);

  /// Тягне довідник із сервера й кладе в памʼять. Викликається на старті.
  ///
  /// Кидає [AuthApiException] при невдачі або [StateError], якщо немає токена.
  Future<void> load() async {
    _types = await _api.fetchContentTypes(accessToken: _requireToken());
  }

  /// `content_type_id` за технічною назвою типу (напр. `UserTraining`).
  ///
  /// `null`, якщо довідник ще не завантажено або такого типу немає.
  int? idByName(String name) {
    for (final type in _types) {
      if (type.name == name) return type.id;
    }
    return null;
  }

  String _requireToken() {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return token;
  }
}
