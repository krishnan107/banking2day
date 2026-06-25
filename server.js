const express = require('express');
const path = require('path');

const app = express();
const PORT = process.env.PORT || 3000;

// Serve static files from banking2day-site folder
app.use(express.static(path.join(__dirname, 'banking2day-site')));

// Serve CMS files from /cms
app.use('/cms', express.static(path.join(__dirname, 'banking2day-cms')));

// Admin page route
app.get('/admin', (req, res) => {
  res.sendFile(path.join(__dirname, 'banking2day-cms', 'admin.html'));
});

// Serve individual CMS files (like admin.html, b2d-cms.js)
app.get('/admin.html', (req, res) => {
  res.sendFile(path.join(__dirname, 'banking2day-cms', 'admin.html'));
});

app.get('/b2d-cms.js', (req, res) => {
  res.sendFile(path.join(__dirname, 'banking2day-cms', 'b2d-cms.js'));
});

// Catch-all: serve the main Banking2Day page or home
app.get('*', (req, res) => {
  // Try to serve the requested file first
  const filePath = path.join(__dirname, 'banking2day-site', `${req.path}.dc.html`);
  res.sendFile(filePath, (err) => {
    // If not found, serve the main Banking2Day page
    res.sendFile(path.join(__dirname, 'banking2day-site', 'Banking2Day.dc.html'), 
      (err) => {
        if (err) res.status(404).send('Page not found');
      }
    );
  });
});

app.listen(PORT, () => {
  console.log(`✓ Banking2Day server running on http://localhost:${PORT}`);
  console.log(`✓ Website: http://localhost:${PORT}`);
  console.log(`✓ Admin CMS: http://localhost:${PORT}/admin.html`);
});
