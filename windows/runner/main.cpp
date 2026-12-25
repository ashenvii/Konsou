#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include "flutter_window.h"
#include "utils.h"

#ifdef ONE_KONSOU
namespace {

// "Local" keeps it to this sign-in: somebody else on the same PC has a list of
// their own.
constexpr wchar_t kRunningName[] = L"Local\\KonsouRunning";

// Marks the window that a second start brings forward.
constexpr wchar_t kWindowMark[] = L"KonsouRunning";

// A closed Konsou syncs for up to three seconds and saves a copy of the list
// before an update.
constexpr ULONGLONG kLongestWait = 8000;
constexpr DWORD kLookAgain = 100;
constexpr UINT kAnswerTime = 500;

BOOL CALLBACK FindMarked(HWND window, LPARAM found) {
  if (!GetProp(window, kWindowMark) || !IsWindowVisible(window)) {
    return TRUE;
  }
  *reinterpret_cast<HWND*>(found) = window;
  return FALSE;
}

// Brings an open Konsou forward. False when there is none, when its window is
// hidden, as it is while it starts or closes, and when it does not answer.
bool ShowOpenKonsou() {
  HWND window = nullptr;
  EnumWindows(FindMarked, reinterpret_cast<LPARAM>(&window));
  if (!window || !SendMessageTimeout(window, WM_NULL, 0, 0, SMTO_ABORTIFHUNG,
                                     kAnswerTime, nullptr)) {
    return false;
  }
  if (IsIconic(window)) {
    ShowWindowAsync(window, SW_RESTORE);
  }
  // an open file window lies over its own
  SetForegroundWindow(GetLastActivePopup(window));
  return true;
}

// Two at once would work on one list. Whether this one is to start: not when
// another is open, else as soon as the other has ended, and after a while in
// any case, so nobody is left without a window.
bool IsToStart() {
  // never closed: Windows lets go of it when the process has really ended
  HANDLE running = CreateMutex(nullptr, FALSE, kRunningName);
  const ULONGLONG give_up = GetTickCount64() + kLongestWait;
  while (!ShowOpenKonsou()) {
    if (!running || WaitForSingleObject(running, kLookAgain) != WAIT_TIMEOUT ||
        GetTickCount64() >= give_up) {
      return true;
    }
  }
  return false;
}

}  // namespace
#endif

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
#ifdef ONE_KONSOU
  if (!IsToStart()) {
    return EXIT_SUCCESS;
  }
#endif

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"konsou", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);
#ifdef ONE_KONSOU
  SetProp(window.GetHandle(), kWindowMark, instance);
#endif

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
