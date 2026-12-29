# MedTrack

A mobile app that helps patients take their medication on time, connecting them with their doctors and caregivers.

Developed by a team of six for the Software Engineering course at FEUP, in 2026.

![A patient's medication for the day, a doctor's view of a patient and a new prescription](screenshots.png)

*A patient's medication for the day, a doctor's view of a patient and a new prescription. The app is in Portuguese.*

## Features

**Doctors**
- Create, edit and reuse digital prescriptions
- Search and manage their patients
- See how well patients stick to their treatment

**Patients**
- Daily medication schedule and list of active medications
- Reminders before and at the time of each dose
- Confirm each dose, with photos to help identify the medication

**Caregivers**
- Follow more than one patient
- Get an alert when a dose is missed

## Technologies

Flutter, Dart, Firebase Authentication and Cloud Firestore.

## How we worked

- Scrum, with a product backlog, sprints and retrospectives
- Unit, integration and system tests, in the `test` folder
- Continuous integration with GitHub Actions
- AI tools throughout development, as encouraged by the course

See [CHANGELOG.md](CHANGELOG.md) for what each release added.

## Running the app

The Firebase settings in this repository are placeholders, so you need your own Firebase project.

1. Create a Firebase project with Authentication (email and password) and Cloud Firestore.
2. Run `flutterfire configure` in the project folder.
3. Run `flutter pub get` and then `flutter run`.

## Note

This is an academic prototype. It is not a medical product and should not be used to manage real treatment. The Firestore rules would need to be stricter before any real use.
