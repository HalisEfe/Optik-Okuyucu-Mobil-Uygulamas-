extension FirstOrDefault<T> on List<T> {
  T? firstOrDefault([T? fallback]) {
    if (isEmpty) return fallback;
    return first;
  }
}


