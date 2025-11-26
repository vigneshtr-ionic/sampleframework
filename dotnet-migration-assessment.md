# .NET Migration Assessment

## Solution inventory
- **Skilltron.sln** includes `PresentationLayer`, `WebAPIService`, `JavascriptCore`, `WebApiThrottle`, and `WebAPIService.Test`.【F:Skilltron.sln†L2-L15】
- **Skilltron/Skilltron.sln** hosts only `PresentationLayer`.【F:Skilltron/Skilltron.sln†L2-L7】
- **SkilltronAzure.sln** contains `PresentationLayer`, `WebAPIService`, and `WebApiThrottle`.【F:SkilltronAzure.sln†L2-L12】
- **CSES-APISolution.sln** references `WebApiThrottle` and `WebAPIService`.【F:CSES-APISolution.sln†L2-L8】
- **DisprzCSESSolution.sln** references `JavascriptCore` and `PresentationLayer`.【F:DisprzCSESSolution.sln†L2-L8】
- **CSES-Listener.sln** references `WebApiThrottle` and `WebAPIService`.【F:CSES-Listener.sln†L2-L8】

## Project inventory and current target frameworks
| Project | Type (assessment) | TargetFrameworkVersion |
| --- | --- | --- |
| PresentationLayer | ASP.NET MVC web app | v4.6.2【F:Skilltron/PresentationLayer.csproj†L7-L19】 |
| WebAPIService | ASP.NET Web API service | v4.7.2【F:WebAPIService/WebAPIService.csproj†L5-L17】 |
| JavascriptCore | ASP.NET MVC helper library/site | v4.7.2【F:JavascriptCore/JavascriptCore.csproj†L6-L19】 |
| WebApiThrottle | Shared framework class library | v4.7.2【F:WebApiThrottle/WebApiThrottle.csproj†L4-L12】 |
| WebAPIService.Test | MSTest unit test project | v4.7.2【F:WebAPIService.Test/WebAPIService.Test.csproj†L3-L14】 |
| DocumentManagerService | WCF/ASMX-style document service | v4.5【F:DocumentManagerService/DocumentManagerService.csproj†L4-L17】 |

## Recommended target frameworks
- **PresentationLayer** and **WebAPIService**: migrate to **net6.0 (ASP.NET Core)** to align with modern LTS and web hosting stack.
- **JavascriptCore**: move to **net6.0** (or **netstandard2.1** if kept as a shared library) after removing `System.Web` dependencies.
- **WebApiThrottle**: retarget to **netstandard2.0/2.1** to remain reusable across services.
- **WebAPIService.Test**: upgrade alongside the web API to **net6.0** using the modern MSTest/NUnit/xUnit runner.
- **DocumentManagerService**: rewrite/port to **net6.0** using **CoreWCF** or REST endpoints; if full rewrite is not feasible, isolate logic into a **netstandard2.1** library consumed by a thin compatibility host.

## Compatibility notes and blockers
- **Legacy ASP.NET dependencies**: `System.Web`, `Microsoft.Web.Infrastructure`, and WebForms pipeline items in `PresentationLayer`, `JavascriptCore`, and `WebAPIService` have no direct .NET Core equivalents; requires migration to ASP.NET Core middleware, routing, and static file handling. Example legacy dependency: `Microsoft.Web.Infrastructure` reference in `DocumentManagerService`.【F:DocumentManagerService/DocumentManagerService.csproj†L101-L104】
- **WCF hosting**: `DocumentManagerService` uses `.svc` and WCF configuration, which are not supported on .NET Core. Port service contracts to **CoreWCF** or replace with REST/gRPC while reusing business logic.
- **Azure Media Services v4 packages**: `DocumentManagerService` depends on `windowsazure.mediaservices` v4.* .NET Framework assemblies.【F:DocumentManagerService/DocumentManagerService.csproj†L105-L119】 These need replacement with the newer `Azure.Media.*` SDKs or REST APIs that support .NET Core.
- **Legacy Aspose binaries**: `DocumentManagerService` references on-premise `Aspose.Pdf`, `Aspose.Slides`, and `Aspose.Words` .NET Framework builds.【F:DocumentManagerService/DocumentManagerService.csproj†L50-L60】 Replace with current Aspose packages that publish `netstandard2.0+` targets or evaluate alternatives (e.g., Syncfusion, Open XML SDK for Word/PowerPoint/PDF generation).
- **Mixed crypto libraries**: `WebAPIService` pulls both classic and portable BouncyCastle assemblies plus `AntiXssLibrary` for input sanitization.【F:WebAPIService/WebAPIService.csproj†L56-L114】 Upgrade to `BouncyCastle.Cryptography` (netstandard) and `Microsoft.Security.Application` replacements (e.g., `Ganss.Xss`) to ensure .NET Core compatibility.
- **AWS SDK v3 for .NET Framework**: `WebAPIService` relies on `AWSSDK.*` net45 binaries.【F:WebAPIService/WebAPIService.csproj†L69-L77】 Swap to the latest AWSSDK packages (netstandard2.0/2.1) when retargeting.
- **Database/ORM and utilities**: `WebAPIService` references `Dapper` net461 and `Cronos` net45 builds.【F:WebAPIService/WebAPIService.csproj†L108-L116】 Update to versions with `netstandard2.0+` support.
- **Testing stack**: `WebAPIService.Test` uses the legacy MSTest runner tied to .NET Framework.【F:WebAPIService.Test/WebAPIService.Test.csproj†L3-L29】 Plan to migrate tests to `net6.0` with `MSTest.TestFramework`/`TestAdapter` or xUnit.

## Migration sequencing suggestions
1. **Extract shared logic** from web projects into new `netstandard2.1` class libraries to reduce `System.Web` surface area.
2. **Upgrade third-party packages** to `netstandard2.0+` where available (Aspose, AWS SDK, Azure SDKs, Dapper, Cronos, BouncyCastle).
3. **Replace WCF hosting** for `DocumentManagerService` with CoreWCF or REST; map Azure Media Services usage to modern SDKs.
4. **Move web front ends** (`PresentationLayer`, `JavascriptCore`) and API (`WebAPIService`) to ASP.NET Core on **net6.0**, replacing configuration, authentication, and middleware equivalents.
5. **Retarget supporting libraries** (`WebApiThrottle`) to `netstandard2.0/2.1` and update unit tests to **net6.0** frameworks.
