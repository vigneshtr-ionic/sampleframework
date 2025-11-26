# Skilltron

## Create Host entry in Mac

- Open Terminal
- Type `sudo nano /etc/hosts`
- Add entry `127.0.0.1 localhost.disprz.com`
- Save the file by pressing Ctrl + O
- Exit with Ctrl + X

## Create Host entry in Windows

- Open location - `C:\Windows\System32\drivers\etc`
- Open hosts in Notepad
- Add entry `127.0.0.1 localhost.disprz.com`
- Save the file
- Restart the Command Prompt

## Development

- Do `npm start` inside the Skilltron folder

## Production

- Do `npm run build -- --env SERVER_URL=https://localhost.disprz.com/SkilltronAPI/ VERSION=2.2.6.060` inside the Skilltron folder

## Analyze Bundle

- Do `npm run start:analyze` inside the Skilltron folder
- New window will be opened when bundling is completed

## ES6 Code Migration

- Modifying existing code - continue to use `React.createClass`
- You can use es6 code syntax in your code
- Whenever you're starting a new component - use `React.Component`
- If you need to expose your class to **window** object you need to stick `React.createClass` methods and adding files to main.js *(This is required for overrides files to work)*
- We don't recommend using mixins with ES6 Classes
- If you want use mixins, try rewriting with HOCs

## Importing and Exporting

- If you're writing a new file make sure you have at least one import in the main.js or file which is already included in main.js (You can import using es6 syntaxes in the main.js)


## Adding files Presentation Layer

- Only add static files to the `PresentationLayer.csproj` *(Example: Images, svg)* *(Do not add JS and SCSS files)

## Migration from gulp

- Instead of `gulp` you can use `npm start`
- Instead of `gulp build` you can use `npm run build`

## Consuming a Module Federated MFE

Refer to the [Federated MFE](https://disprz.atlassian.net/l/cp/1FeuUw9L) documentation