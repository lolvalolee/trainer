import '../../domain/models/custom_form.dart';
import '../services/custom_form_api.dart';
import 'auth_repository.dart';

/// The source of the user's custom forms.
///
/// It does not store the token itself — it takes it from [AuthRepository]
/// before every request, so the token is always current.
class CustomFormRepository {
  CustomFormRepository({
    required CustomFormApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final CustomFormApi _api;
  final AuthRepository _auth;

  Future<List<CustomForm>> fetchForms() {
    final token = _requireToken();
    return _api.fetchForms(accessToken: token);
  }

  Future<CustomForm> createForm({
    required String value,
    required List<String> keys,
    required List<CustomFormItem> items,
  }) {
    final token = _requireToken();
    return _api.createForm(
      accessToken: token,
      value: value,
      keys: keys,
      items: items,
    );
  }

  Future<void> deleteForm({required int id}) {
    final token = _requireToken();
    return _api.deleteForm(accessToken: token, id: id);
  }

  String _requireToken() {
    final token = _auth.tokenOrThrow;
    return token;
  }
}
