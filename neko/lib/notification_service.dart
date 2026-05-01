import 'package:flutter/services.dart';

class NekoNotification {
  final String? title;
  final String? text;
  final String packageName;
  final int postTime;

  NekoNotification({
    this.title,
    this.text,
    required this.packageName,
    required this.postTime,
  });

  factory NekoNotification.fromMap(Map<dynamic, dynamic> map) {
    return NekoNotification(
      title: map['title'],
      text: map['text'],
      packageName: map['packageName'],
      postTime: map['postTime'],
    );
  }
}

class NekoNotificationListener {
  static const EventChannel _notificationChannel = EventChannel('com.example.neko/notifications');
  
  Stream<NekoNotification> get notificationStream {
    return _notificationChannel.receiveBroadcastStream().map((event) {
      return NekoNotification.fromMap(event as Map<dynamic, dynamic>);
    });
  }
}
