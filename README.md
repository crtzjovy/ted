# Nector (iOS, SwiftUI)
Forex study app for iPhone. Login with a local account (stored on the phone, Keychain, optional Face ID lock). Tabs: Learn (56 lessons + 15 practical lessons), Quiz (79 questions), Calculator (all majors, minors, exotics, gold, silver, oil, indices, crypto), Trade, Profile. Progress is saved per account on the phone.
The Trade tab works offline with simulated prices. Live quotes are optional and need internet and a free Twelve Data key.

## Build the IPA
- From a computer: upload everything in this folder, including `.github`, to a GitHub repository.
- From an iPhone: upload `Nector_iOS.zip` as it is, then use Add file > Create new file, name it
  `.github/workflows/build.yml` and paste the contents of build.yml.
- Open Actions > "Build Nector", wait for the green tick, and download **Nector-ipa**.

## Install
The IPA is unsigned. Sign and install it with Sideloadly on a Windows PC or Mac.
With a free Apple ID it expires after 7 days. TestFlight and the App Store need a paid Apple Developer account.
