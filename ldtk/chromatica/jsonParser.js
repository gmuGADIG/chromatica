import fs from 'node:fs';
import {parseArgs} from 'node:util';

/* 
use: run with CLA --xOffset=? --yOffset=? --domain=? --level=?

xOffset and yOffset is the desired amount of world coord pixels you want to shift the entire world by.
domain is the WORLDID of the filename.
level is the maximum level number for the specified domain.

*/

const options = {
  xOffset: 
  {
    type: 'string',
    short: 'x',
  },
  yOffset: 
  {
    type: 'string',
    short: 'y'
  },
  domain: 
  {
    type: 'string',
    short: 'd'
  },
  level:
  {
    type: 'string',
    short: 'l'
  }
};

let {values: {xOffset, yOffset, domain, level}} = parseArgs({options});

xOffset = Number(xOffset);
yOffset = Number(yOffset);
level = Number(level);

for (let lvl = 0; lvl <= level; lvl++)
{
    const filename = domain + '_Level' + lvl + '.ldtkl';
    const jsonData = fs.readFileSync(filename, 'utf8');
    const jsonObj = JSON.parse(jsonData);

    const oldX = jsonObj.worldX;
    jsonObj.worldX = Number(jsonObj.worldX) + xOffset;
    console.log('X: ' + oldX + ' --> ' + jsonObj.worldX);

    const oldY = jsonObj.worldY;
    jsonObj.worldY = Number(jsonObj.worldY) + yOffset;
    console.log('Y: ' + oldY + ' --> ' + jsonObj.worldY);

    jsonObj.useAutoIdentifier = false;

    fs.truncateSync(filename);
    fs.writeFileSync(filename, JSON.stringify(jsonObj, null, 4));
}


