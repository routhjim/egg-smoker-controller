#pragma once
#include "Arduino.h"
enum { HTTP_GET = 1, HTTP_POST = 2 };
#define CONTENT_LENGTH_UNKNOWN ((size_t)-1)
class WebServer {
 public:
  explicit WebServer(int) {}
  std::map<std::string, std::function<void()>> routes;
  std::map<std::string, std::string> args;
  std::string body; int code = 0;
  void on(const char *path, int, std::function<void()> fn) { routes[path] = fn; }
  void onNotFound(std::function<void()>) {}
  void begin() {}
  void handleClient() {}
  void setContentLength(size_t) {}
  void send(int c, const char *, const String &b) { code = c; body = b.s; }
  void send(int c, const char *, const char *b) { code = c; body = b; }
  void send_P(int c, const char *, const char *b) { code = c; body = b; }
  void sendContent(const String &b) { body += b.s; }
  bool hasArg(const char *n) { return args.count(n) > 0; }
  String arg(const char *n) { return String(args.count(n) ? args[n] : std::string()); }
  // test hook: run a route as if a browser had asked for it
  std::string request(const std::string &path, std::map<std::string, std::string> a = {}) {
    args = a; body.clear(); code = 0; routes.at(path)(); return body;
  }
};
