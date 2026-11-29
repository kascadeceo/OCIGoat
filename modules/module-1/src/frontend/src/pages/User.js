import { useEffect, useState } from 'react';
import { Container, Typography, Table, TableBody, TableCell, TableContainer, TableHead, TableRow, Paper, Button, Stack } from '@mui/material';
import Page from '../components/Page';
import httpService from '../common/httpService';

export default function User() {
  const [users, setUsers] = useState([]);

  useEffect(() => {
    httpService
      .post('/get-users')
      .then((response) => {
        setUsers(response.data.users);
      })
      .catch((error) => {
        console.error(error);
      });
  }, []);

  const handleBan = (email) => {
    httpService.post('/ban-user', { email }).then(() => {
      setUsers(users.map((u) => (u.email === email ? { ...u, banned: 'true' } : u)));
    });
  };

  const handleUnban = (email) => {
    httpService.post('/unban-user', { email }).then(() => {
      setUsers(users.map((u) => (u.email === email ? { ...u, banned: 'false' } : u)));
    });
  };

  const handleDelete = (email) => {
    httpService.post('/delete-user', { email }).then(() => {
      setUsers(users.filter((u) => u.email !== email));
    });
  };

  return (
    <Page title="User Management">
      <Container>
        <Typography variant="h4" sx={{ mb: 3 }}>
          User Management
        </Typography>
        <TableContainer component={Paper}>
          <Table>
            <TableHead>
              <TableRow>
                <TableCell>Name</TableCell>
                <TableCell>Email</TableCell>
                <TableCell>Role</TableCell>
                <TableCell>Status</TableCell>
                <TableCell>Actions</TableCell>
              </TableRow>
            </TableHead>
            <TableBody>
              {users.map((u) => (
                <TableRow key={u.email}>
                  <TableCell>{u.name}</TableCell>
                  <TableCell>{u.email}</TableCell>
                  <TableCell>{u.role}</TableCell>
                  <TableCell>{u.banned === 'true' ? 'Banned' : 'Active'}</TableCell>
                  <TableCell>
                    <Stack direction="row" spacing={1}>
                      {u.banned === 'true' ? (
                        <Button size="small" variant="outlined" onClick={() => handleUnban(u.email)}>
                          Unban
                        </Button>
                      ) : (
                        <Button size="small" variant="outlined" color="warning" onClick={() => handleBan(u.email)}>
                          Ban
                        </Button>
                      )}
                      <Button size="small" variant="outlined" color="error" onClick={() => handleDelete(u.email)}>
                        Delete
                      </Button>
                    </Stack>
                  </TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        </TableContainer>
      </Container>
    </Page>
  );
}
