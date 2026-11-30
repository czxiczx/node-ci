const { createServer } = require('node:http');

const message = 'Hello world';
const port = process.env.PORT;

if (port) {
  createServer((_request, response) => {
    response.setHeader('Content-Type', 'text/plain; charset=utf-8');
    response.end(`${message}\n`);
  }).listen(Number(port), '127.0.0.1');
} else {
  console.log(message);
}
