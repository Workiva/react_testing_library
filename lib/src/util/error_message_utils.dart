// Copyright 2021 Workiva Inc.
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

@JS()
library react_testing_library.src.util.error_message_utils;

import 'dart:html' show Element;

import 'package:js/js.dart' show JS;
import 'package:js/js_util.dart' as js_util;

import 'package:react_testing_library/src/dom/config/configure.dart' show configure;

/// Builds and configures react-testing-library to use a custom value for `JsConfig.getElementError`
/// if any queries fail in the current test.
void setEphemeralElementErrorMessage(
  Object? Function(Object? originalMessage, Element container) customErrorMessageBuilder, {
  StackTrace? jsStackTrace,
}) {
  TestingLibraryElementError buildCustomDartGetElementError(Object? originalMessage, Element container) {
    return TestingLibraryElementError.fromJs(
      buildJsGetElementError(customErrorMessageBuilder(originalMessage, container), container),
      jsStackTrace,
    );
  }

  configure(getElementError: buildCustomDartGetElementError);
}

/// Catches any potential `JsError`s thrown by JS query function by calling [getJsQueryResult],
/// preserving the stack trace of the error thrown from JS by throwing a [TestingLibraryElementError].
T withErrorInterop<T>(T Function() getJsQueryResult) {
  try {
    return getJsQueryResult();
  } catch (e, st) {
    if (_isJsError(e) && js_util.getProperty<Object?>(e, 'name') == 'TestingLibraryElementError') {
      throw TestingLibraryElementError.fromJs(e, st);
    } else {
      rethrow;
    }
  }
}

/// Whether [e] is a native JS `Error`.
///
/// An `is JsError` check on a `@JS` interop class is not reliable in Dart 3 (it is false for
/// thrown native errors), so duck-type on the `name` property instead.
bool _isJsError(Object? e) {
  if (e == null || e is TestingLibraryElementError) return false;
  try {
    return js_util.getProperty<Object?>(e, 'name') is String;
  } catch (_) {
    return false;
  }
}

/// A custom error class to be used when a react_testing_library test fails.
class TestingLibraryElementError extends Error {
  TestingLibraryElementError(this.message, [this.jsStackTrace]) : super();

  factory TestingLibraryElementError.fromJs(/*JsError*/ dynamic jsError, [StackTrace? jsStackTrace]) {
    StackTrace? stack;
    if (_isJsError(jsError)) {
      final jsErrorStack = js_util.getProperty<Object?>(jsError as Object, 'stack') as String?;
      stack = jsStackTrace ?? (jsErrorStack != null ? StackTrace.fromString(jsErrorStack) : null);
    }
    return TestingLibraryElementError(jsError.toString(), stack);
  }

  final String message;
  final StackTrace? jsStackTrace;

  @override
  String toString() =>
      '$message\n\n'
      '------------------------------\n'
      'Query Failure Stack Trace:\n'
      '$jsStackTrace\n'
      '------------------------------';
}

@JS('Error')
class JsError {
  external String get name;
  external set name(String value);

  external String get message;
  external set message(String value);

  external String? get stack;
  external set stack(String? value);
}

@JS('rtl.buildJsGetElementError')
external JsError buildJsGetElementError(Object? message, Element container);
