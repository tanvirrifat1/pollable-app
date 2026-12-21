import '../repositories/notification_repository.dart';

class ConnectNotificationsUseCase {
  final NotificationRepository repository;

  ConnectNotificationsUseCase(this.repository);

  Future<void> call() => repository.connect();
}