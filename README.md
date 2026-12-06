# Milestone

An automatic mileage tracker for UK drivers, for iPhone.

- Records each drive automatically.
- Each drive has two buttons: Personal and Business.
- Calculates the claim at the HMRC approved mileage rates, with the 10,000-mile band.
- Makes a PDF report for each completed month, ready to send by email.
- All data stays on the phone.

## Build

You need Xcode 27 and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
scripts/build.sh   # generate the project and build for the simulator
scripts/run.sh     # build, install and start on the simulator
scripts/test.sh    # run the unit tests
```

## Licence

MIT. See [LICENSE](LICENSE).
