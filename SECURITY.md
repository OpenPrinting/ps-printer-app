Security Policy
===============

This file describes how to report security issues in the PostScript Printer
Application. It follows the [OpenPrinting security policy used by
CUPS](https://github.com/OpenPrinting/cups/blob/master/SECURITY.md); see that
file for how OpenPrinting assesses, fixes and discloses vulnerabilities.


Supported Versions
------------------

The PostScript Printer Application has no versioned source releases. Security
fixes go into the `master` branch and ship in new builds of:

- the Snap (`ps-printer-app` in the Snap Store), and
- the OCI container image (Rock) built from this repository.

Please check that an issue still exists in the current `master` branch or the
latest Snap or OCI image before reporting it.


Reporting a Security Vulnerability
----------------------------------

Report vulnerabilities privately through the GitHub security advisory page:
<https://github.com/OpenPrinting/ps-printer-app/security/advisories/new>.

Do not open a public issue for a vulnerability.

Provide details, impact, a reproducer, the affected Snap revision, OCI image
tag or commit, any workarounds, and a patch, if you have one.

Much of the code that runs in this Printer Application comes from other
projects. If the issue is in one of them, please report it there:

- [PAPPL](https://github.com/michaelrsweet/pappl/security)
- [pappl-retrofit](https://github.com/OpenPrinting/pappl-retrofit/security)
- [libcupsfilters](https://github.com/OpenPrinting/libcupsfilters/security)
- [libppd](https://github.com/OpenPrinting/libppd/security)
- [CUPS](https://github.com/OpenPrinting/cups/security) (including the CUPS
  backends shipped in the Snap)

If you are unsure which project is affected, report it here and we will
forward it.


Regular Bugs
------------

Report bugs that are not security vulnerabilities on the public issue tracker:
<https://github.com/OpenPrinting/ps-printer-app/issues>.
