# Plenara 2

Choose someone in Contacts or type their name. Pick how often you’d like to catch up. Add the last date you remember, or leave it blank to see them today.

Tap Text or Call to open the corresponding iPhone app. After you’ve talked, tap We caught up and write down anything you want to ask about next time. Tomorrow moves the suggestion by a day. You can change or remove a check-in from the person’s history.

Family members can have a birthday, an approximate age, or both. Without a birth year the app adds a year to the estimate on each anniversary of the entry. February 29 birthdays appear on March 1 in other years.

The bell turns on local reminders. Plenara schedules up to 60 upcoming dates and refreshes them when you return or make changes. It keeps a separate file in Application Support called PlenaraV2.json. It doesn’t read older data, send notes to a server, or sync edits with Contacts.

## Development

Open Plenara.xcodeproj. The project can be regenerated with XcodeGen from project.yml. Use a dedicated iPhone simulator with the default sample contacts. The Plenara scheme runs Release UI tests with a separate simulator file. Compile App/People.swift and ModelTests/main.swift together to run the calendar and storage checks.

The device build excludes simulator sample data and test launch options. Use the existing Plenara signing identity and increment the build number in project.yml before each new TestFlight upload.
