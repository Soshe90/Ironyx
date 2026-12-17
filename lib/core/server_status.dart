/// Whether [status] is an HTTP 5xx, as the Supabase SDKs report it: a string
/// that can also be null or a database code such as "42501".
///
/// The server was reached and could not answer. That is neither "you are
/// offline" nor anything the user did, so it gets its own message.
bool isServerFault(String? status) {
  final int? code = status == null ? null : int.tryParse(status);
  return code != null && code >= 500 && code < 600;
}
