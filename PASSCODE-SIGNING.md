После переподписи IPA проверьте App Groups у приложения и расширений. OSStatus -34018 означает отсутствие нужного entitlement. Проверка исходного IPA не покрывает изменения установщика.

На macOS: `python3 check-passcode-signing.py FINAL-SIGNED.ipa`. Для основного приложения нужна группа `group.<CFBundleIdentifier>` в подписанных entitlements и профиле.
Не менять группу между обновлениями: ранее сохранённый код может стать недоступен.
При наличии embedded.mobileprovision проверяется также разрешение application-identifier для подписанного приложения.
