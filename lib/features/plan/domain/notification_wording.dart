/// How much a reminder says where others might see it, such as on the lock
/// screen. Chosen in Settings → Privacy.
enum NotificationWording {
  /// Names the prayer and the stage, with action buttons.
  detailed('Detailed'),

  /// Reveals neither the prayer nor its status: "A reminder is waiting."
  discreet('Discreet');

  const NotificationWording(this.label);

  final String label;
}
