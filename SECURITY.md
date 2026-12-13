# Security Policy

## About this project

One More · 一局 is a fully offline mini-game collection for HarmonyOS NEXT (ArkTS / ArkUI). It has **no network access, no analytics, no advertising, no in-app purchases, and no user tracking**. There is no server-side component and no account system in the app itself (the single third-party runtime dependency, Game Service Kit, is used only for the compliance-mandated account/anti-addiction check).

The [privacy policy](https://awesome639.github.io/onemore-privacy/) documents the data handling in detail.

## Supported versions

| Version | Status |
|---|---|
| v2.0.1 (shipped, via AppGallery invitation test) | Supported |
| v2.1.0 (in development) | Receives security fixes as it is built |
| v1.x | No longer supported |

## Reporting a vulnerability

Please **do not open a public issue** for a security concern. Contact the maintainer directly:

- Email: **12610701@mail.sustech.edu.cn** (SUSTech)

Include a description, the affected version / build, and reproduction steps if possible. You'll get a response once it's triaged; fixes for confirmed issues in the shipped version are prioritised.

## A note on `build-profile.json5`

This repository contains a `build-profile.json5` with `storePassword` / `keyPassword` fields. Their values are **DevEco-generated ciphertext** (`000000<prefix><hex>`), encrypted against the local keystore of the machine that produced them. They are not usable credentials off that machine and cannot be used to sign or distribute the app.

A `build-profile.json5.example` template is provided for building locally. Please do **not** report these fields as leaked secrets — the CI step `Verify no secrets committed` explicitly allowlists the two known ciphertext prefixes. See [issue #2](https://github.com/AWEsome639/one-more/issues/2) and the [CI postmortem](https://github.com/AWEsome639/one-more/issues/4) for the full reasoning.

Reports about an actually usable credential in the repository, however, are very welcome.

## Scope

As an offline, single-device app, the realistic attack surface is local: bundled content, on-device preferences/progress data, and the installed `.hap` package itself. Reports about remote exploitation, server compromise, or account data are unlikely to apply here.
