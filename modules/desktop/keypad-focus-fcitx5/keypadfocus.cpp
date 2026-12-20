#include <fcitx/addonfactory.h>
#include <fcitx/addoninstance.h>
#include <fcitx/addonmanager.h>
#include <fcitx/event.h>
#include <fcitx/instance.h>

#include <memory>
#include <unistd.h>

namespace {

class KeypadFocus final : public fcitx::AddonInstance {
public:
  explicit KeypadFocus(fcitx::AddonManager *manager)
      : instance_(manager->instance()) {
    focusIn_ = instance_->watchEvent(
        fcitx::EventType::InputContextFocusIn, fcitx::EventWatcherPhase::Default,
        [this](fcitx::Event &) { notify(true); });
    focusOut_ = instance_->watchEvent(
        fcitx::EventType::InputContextFocusOut,
        fcitx::EventWatcherPhase::Default,
        [this](fcitx::Event &) { notify(false); });
  }

private:
  void notify(bool show) {
    if (active_ == show) {
      return;
    }
    active_ = show;
    if (fork() == 0) {
      execl("/run/current-system/sw/bin/noctalia", "noctalia", "msg", "plugin",
            "tb321fu/keypad:control", "all", show ? "show" : "hide",
            static_cast<char *>(nullptr));
      _exit(127);
    }
  }

  fcitx::Instance *instance_;
  int active_ = -1;
  std::unique_ptr<fcitx::HandlerTableEntry<fcitx::EventHandler>> focusIn_;
  std::unique_ptr<fcitx::HandlerTableEntry<fcitx::EventHandler>> focusOut_;
};

class KeypadFocusFactory final : public fcitx::AddonFactory {
public:
  fcitx::AddonInstance *create(fcitx::AddonManager *manager) override {
    return new KeypadFocus(manager);
  }
};

} // namespace

FCITX_ADDON_FACTORY_V2(keypadfocus, KeypadFocusFactory);
