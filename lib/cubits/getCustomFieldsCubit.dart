import 'package:flutter_bloc/flutter_bloc.dart' show Cubit;
import 'package:project/helper/utils/generalImports.dart';
import 'package:project/repositories/customFieldsRepository.dart';
sealed class GetCustomFieldsState {
  const GetCustomFieldsState();
  List<CustomField> get fields => switch (this) {
    GetCustomFieldsSuccess(:final List<CustomField> fields) => fields,
    _ => const <CustomField>[],
  };
}
final class GetCustomFieldsInitial extends GetCustomFieldsState {
  const GetCustomFieldsInitial();
}
final class GetCustomFieldsProgress extends GetCustomFieldsState {
  const GetCustomFieldsProgress();
}
final class GetCustomFieldsSuccess extends GetCustomFieldsState {
  const GetCustomFieldsSuccess(this.fields);
  @override
  final List<CustomField> fields;
}
final class GetCustomFieldsFailure extends GetCustomFieldsState {
  const GetCustomFieldsFailure(this.errorMessage);
  final String errorMessage;
}
class GetCustomFieldsCubit extends Cubit<GetCustomFieldsState> {
  GetCustomFieldsCubit(this._customFieldsRepository)
    : super(const GetCustomFieldsInitial());
  final CustomFieldsRepository _customFieldsRepository;
  Future<List<CustomField>> getCustomFields({
    required String module,
    bool forceRefresh = false,
  }) async {
    emit(const GetCustomFieldsProgress());
    try {
      final List<CustomField> fields = await _customFieldsRepository
          .getCustomFields(module: module, forceRefresh: forceRefresh);
      if (isClosed) return const <CustomField>[];
      emit(GetCustomFieldsSuccess(fields));
      return fields;
    } catch (e) {
      if (isClosed) return const <CustomField>[];
      emit(GetCustomFieldsFailure(e.toString()));
      return const <CustomField>[];
    }
  }
}