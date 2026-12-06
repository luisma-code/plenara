/* Set child-process storage before a renderer or dependency can write. */
const {execFileSync} = require('node:child_process');
const path = require('node:path');
const fs = require('node:fs');
const executable = fs.realpathSync(process.execPath);
if (!executable.startsWith('/Volumes/MacExt/DeveloperData/')) throw new Error('Run Plenara with its Node runtime on MacExt');
const python = path.resolve(path.dirname(executable), '../../python/bin/python3');
const values = JSON.parse(execFileSync(python, ['-B', path.join(__dirname, 'storage_paths.py'), 'environment'], {encoding: 'utf8', timeout: 30000}));
Object.assign(process.env, values);
const externalRequire = require('node:module').createRequire(path.join(values.PLENARA_NODE_MODULES, '..', 'package.json'));
module.exports = {...values, requireExternal(name) {
  const resolved = fs.realpathSync(externalRequire.resolve(name));
  if (!resolved.startsWith('/Volumes/MacExt/DeveloperData/')) throw new Error('Plenara dependencies must be on MacExt');
  return externalRequire(name);
}};
