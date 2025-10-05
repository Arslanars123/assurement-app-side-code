// Backend endpoint example for role determination
// Add this to your Node.js/Express backend server

app.post('/determine-user-roles', async (req, res) => {
  try {
    const { email } = req.body;
    
    if (!email) {
      return res.status(400).json({
        success: false,
        error: 'Email is required'
      });
    }

    console.log('Determining roles for email:', email);

    // Query all collections where email might appear
    const [users, projects, companies] = await Promise.all([
      // Check users collection
      db.collection('users').find({ 
        $or: [
          { email: email },
          { username: email }
        ]
      }).toArray(),
      
      // Check projects collection for project managers
      db.collection('projects').find({
        $or: [
          { 'projectManagers.email': email },
          { 'projectManagers.username': email },
          { 'workers.email': email },
          { 'workers.username': email }
        ]
      }).toArray(),
      
      // Check companies collection for admins
      db.collection('companies').find({
        $or: [
          { 'admins.email': email },
          { 'admins.username': email }
        ]
      }).toArray()
    ]);

    console.log('Query results:', {
      users: users.length,
      projects: projects.length,
      companies: companies.length
    });

    // Determine roles based on query results
    const roles = {
      isAdmin: false,
      isProjectManager: false,
      isWorker: false
    };

    // Check for Admin role
    const userInUsers = users.find(user => 
      (user.email === email || user.username === email) && 
      user.role === 'Admin'
    );
    
    const userInCompanies = companies.find(company => 
      company.admins && company.admins.some(admin => 
        admin.email === email || admin.username === email
      )
    );

    if (userInUsers || userInCompanies) {
      roles.isAdmin = true;
    }

    // Check for Project Manager role
    const isProjectManagerInUsers = users.find(user => 
      (user.email === email || user.username === email) && 
      user.role === 'Project Manager'
    );
    
    const isProjectManagerInProjects = projects.find(project => 
      project.projectManagers && project.projectManagers.some(pm => 
        pm.email === email || pm.username === email
      )
    );

    if (isProjectManagerInUsers || isProjectManagerInProjects) {
      roles.isProjectManager = true;
    }

    // Check for Worker role
    const isWorkerInUsers = users.find(user => 
      (user.email === email || user.username === email) && 
      user.role === 'Worker'
    );
    
    const isWorkerInProjects = projects.find(project => 
      project.workers && project.workers.some(worker => 
        worker.email === email || worker.username === email
      )
    );

    if (isWorkerInUsers || isWorkerInProjects) {
      roles.isWorker = true;
    }

    // Special case: Worker assigned as project manager gets only Project Manager role
    if (roles.isWorker && roles.isProjectManager) {
      roles.isWorker = false; // Remove Worker role if they're also a project manager
    }

    console.log('Determined roles:', roles);

    res.json({
      success: true,
      ...roles,
      message: 'Roles determined successfully'
    });

  } catch (error) {
    console.error('Error determining user roles:', error);
    res.status(500).json({
      success: false,
      error: 'Internal server error',
      message: 'Failed to determine user roles'
    });
  }
});

// Alternative implementation using aggregation pipeline
app.post('/determine-user-roles-aggregation', async (req, res) => {
  try {
    const { email } = req.body;
    
    if (!email) {
      return res.status(400).json({
        success: false,
        error: 'Email is required'
      });
    }

    // Use aggregation to find all roles for the email
    const pipeline = [
      {
        $unionWith: {
          from: 'projects',
          pipeline: [
            {
              $match: {
                $or: [
                  { 'projectManagers.email': email },
                  { 'projectManagers.username': email },
                  { 'workers.email': email },
                  { 'workers.username': email }
                ]
              }
            },
            {
              $project: {
                isAdmin: false,
                isProjectManager: {
                  $or: [
                    { $in: [email, '$projectManagers.email'] },
                    { $in: [email, '$projectManagers.username'] }
                  ]
                },
                isWorker: {
                  $or: [
                    { $in: [email, '$workers.email'] },
                    { $in: [email, '$workers.username'] }
                  ]
                }
              }
            }
          ]
        }
      },
      {
        $unionWith: {
          from: 'companies',
          pipeline: [
            {
              $match: {
                $or: [
                  { 'admins.email': email },
                  { 'admins.username': email }
                ]
              }
            },
            {
              $project: {
                isAdmin: {
                  $or: [
                    { $in: [email, '$admins.email'] },
                    { $in: [email, '$admins.username'] }
                  ]
                },
                isProjectManager: false,
                isWorker: false
              }
            }
          ]
        }
      },
      {
        $group: {
          _id: null,
          isAdmin: { $max: '$isAdmin' },
          isProjectManager: { $max: '$isProjectManager' },
          isWorker: { $max: '$isWorker' }
        }
      }
    ];

    const result = await db.collection('users').aggregate(pipeline).toArray();
    
    const roles = result.length > 0 ? result[0] : {
      isAdmin: false,
      isProjectManager: false,
      isWorker: false
    };

    // Special case: Worker assigned as project manager gets only Project Manager role
    if (roles.isWorker && roles.isProjectManager) {
      roles.isWorker = false;
    }

    res.json({
      success: true,
      ...roles,
      message: 'Roles determined successfully'
    });

  } catch (error) {
    console.error('Error determining user roles:', error);
    res.status(500).json({
      success: false,
      error: 'Internal server error',
      message: 'Failed to determine user roles'
    });
  }
});
