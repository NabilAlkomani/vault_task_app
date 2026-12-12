import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  final String message;

  const Failure(this.message);

  @override
  List<Object> get props => [message];
}

class DatabaseFailure extends Failure {
  const DatabaseFailure([super.message = 'حدث خطأ في قاعدة البيانات المحلية']);
}

class EncryptionFailure extends Failure {
  const EncryptionFailure([
    super.message = 'فشل في عملية التشفير أو فك التشفير',
  ]);
}

class StorageFailure extends Failure {
  const StorageFailure([super.message = 'حدث خطأ في الوصول إلى ملفات الجهاز']);
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}
