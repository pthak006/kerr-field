const { execSync } = require('child_process');

exports.default = async function(context) {
  // Strip resource forks and extended attributes that break codesign
  const appPath = `${context.appOutDir}/${context.packager.appInfo.productFilename}.app`;
  console.log(`Cleaning extended attributes from: ${appPath}`);
  execSync(`xattr -cr "${appPath}"`, { stdio: 'inherit' });
  execSync(`dot_clean "${appPath}"`, { stdio: 'inherit' });
};
