#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>
#include <appmodel.h>
#include <shobjidl.h>

#include "flutter_window.h"
#include "utils.h"

// Shell identity of the unpackaged (ZIP) application, and the Windows
// counterpart of APPLICATION_ID in linux/CMakeLists.txt — keep the two
// identical. Windows uses it to group and pin taskbar entries by APPLICATION
// rather than by exe path, which is what makes a pinned shortcut survive a move
// or rename of the binary.
//
// An MSIX (Microsoft Store) install already has an identity: the package's own
// AppUserModelID, which its Start menu tile and any taskbar pin point at.
// Overriding it there would split the running window from its pin, so the
// explicit ID is set only when the process has no package identity.
constexpr wchar_t kAppUserModelId[] = L"com.sbitfire.LearnAnywhere";

namespace {

// True when the process runs from an installed MSIX package.
bool IsPackaged() {
  UINT32 length = 0;
  return ::GetCurrentPackageFullName(&length, nullptr) !=
         APPMODEL_ERROR_NO_PACKAGE;
}

}  // namespace

// Product name shown in the title bar and taskbar. Must match the window title
// set in linux/runner/my_application.cc and ProductName in Runner.rc.
constexpr wchar_t kWindowTitle[] = L"Learn Anywhere";

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  // Must happen before any window is created for the shell to honour it.
  if (!IsPackaged()) {
    ::SetCurrentProcessExplicitAppUserModelID(kAppUserModelId);
  }

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(kWindowTitle, origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
