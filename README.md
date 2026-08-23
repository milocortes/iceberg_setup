# Apache Iceberg Course - Docker Setup

This Docker setup provides a complete, production-like environment for setup Apache Iceberg with:
- **RustFS**: A Local S3-compatible object storage for table data
- **Polaris**: Apache Iceberg REST Catalog
- **Jupyter Notebook**: Interactive Python notebook with PySpark and Iceberg support

You should have found this repositories along with the course videos here (TODO LINK), please check them out if you haven't.

## Version Configuration

All versions are centrally managed in the `.env` file:

Current pinned versions:

- **Iceberg**: 1.10.0 (released September 5, 2025)
- **Polaris**: latest

To update versions, simply edit the `.env` file and rebuild:

```bash
docker compose up -d --build
```

## Prerequisites

- Docker Desktop installed and running
- At least 8GB of RAM allocated to Docker
- At least 10GB of free disk space

## Quick Start

1. **Start all services**:
   ```bash
   docker compose up -d
   ```

2. **Wait for services to be ready** (approximately 1-2 minutes):
   ```bash
   docker compose logs -f
   ```
   Press `Ctrl+C` to stop following logs once services are running.

3. **Access the services**:
   - **Jupyter Notebook**: http://localhost:8888 (no password) - **Start here!**
   - **RustFS Console**: http://localhost:9001 (admin/password) - View your data
   - **Polaris API**: http://localhost:8181

4. **Open the demo notebook**:
- Direct link: http://localhost:8888/lab/tree/work/E1.1%20-%20OpenLakehouse.ipynb
   - Run through the cells to see Iceberg with Polaris and RustFS


## Service Details

### RustFS (S3-Compatible Storage)

RustFS provides S3-compatible object storage for Iceberg table data.

**Configuration**:
- **API Port**: 9000
- **Console Port**: 9001
- **Username**: admin
- **Password**: password
- **Bucket**: warehouse
- **Data directory**: `./data/rustfs`

**Access the Console**:
- URL: http://localhost:9001
- Login with admin/password
- Browse the `warehouse` bucket to see your Iceberg table files

### Polaris Iceberg REST Catalog

The Polaris catalog provides a REST API for managing Iceberg table metadata. It's configured with in-memory persistence for Catalog entries and RustFS for table metadata.

**Configuration**:
- Port: 8181
- Data directory: `./data/polaris`
- Storage: RustFS S3 (s3://warehouse/)
- OAuth2 credentials automatically generated on first start

**Initialization**:
The Polaris catalog is automatically initialized with:
- S3 storage configuration pointing to RustFS
- OAuth2 credentials (root:s3cr3t defined in .env)

The `polaris-setup` service runs `bootstrap-catalog.sh` on startup to configure the catalog.


#### Catalog configuration for Polaris with OAuth2
- Polaris Type = rest
- Polaris uri = http://polaris:8181/api/catalog
- Polaris warehouse = quickstart_catalog
- Polaris credential = ${POLARIS_CLIENT_ID}:${POLARIS_CLIENT_SECRET}
- Polaris scope=PRINCIPAL_ROLE:ALL
- Polaris oauth2-server-uri=http://polaris:8181/api/catalog/v1/oauth/tokens
- Polaris header.X-Iceberg-Access-Delegation=vended-credentials
- Polaris io-impl=org.apache.iceberg.aws.s3.S3FileIO
- defaultCatalog=polaris

### Jupyter Notebook with PySpark

The Jupyter environment comes pre-configured with:
- PyIceberg library
- DuckDB, Pandas, Polars, Matplotlib, Seaborn

**Access**:
- URL: http://localhost:8888
- Notebooks directory: `./notebooks`
- Data directory: `./data/jupyter`

**Catalog Configuration**:
- The demo notebook uses the **Polaris REST catalog** with **RustFS S3 storage**
- Metadata managed by Polaris (centralized, REST API)
- Table data stored in RustFS (s3://warehouse/)
- **This is a production-like pattern** - same architecture as using Polaris with real S3/Azure/GCS
- OAuth2 authentication configured automatically

**Sample notebook**: `E1.1 - OpenLakehouse.ipynb` is provided with examples of:
- Creating Iceberg tables
- Querying data
- ACID transactions
- Time travel
- Schema evolution
- Partitioning


## Data Persistence

All data is stored locally in the `./data` directory:
- `./data/rustfs`: RustFS object storage (Iceberg table data)
- `./data/polaris`: Polaris catalog metadata
- `./data/jupyter`: Jupyter user data

This ensures that your data persists even when containers are stopped.


## Common Commands

**Start all services**:
```bash
docker compose up -d
```

**Stop all services**:
```bash
docker compose down
```

**View logs**:
```bash
# All services
docker compose logs -f

# Specific service
docker compose logs -f jupyter
docker compose logs -f polaris
docker compose logs -f rustfs
```

**Restart a service**:
```bash
docker compose restart jupyter
```

**Rebuild and restart (after config changes)**:
```bash
docker compose up -d --build
```

## Troubleshooting

### Services not starting

Check if ports are already in use:
```bash
# macOS/Linux
lsof -i :8888  # Jupyter
lsof -i :9000  # RustFS API
lsof -i :9001  # RustFS Console
lsof -i :8181  # Polaris
```

### Check service health

```bash
# Check if containers are running
docker compose ps

# Check specific service logs
docker compose logs jupyter
```

### Connection refused errors

- Make sure all services are fully started (check logs)
- Services may take 1-2 minutes to initialize
- Verify network connectivity: `docker network ls`


### Permission errors

If you encounter permission errors with data directories:
```bash
chmod -R 755 data/
```

### Reset everything

To start fresh:
```bash
docker compose down -v
rm -rf data/*
docker compose up -d --build
```

## Architecture

```
┌───────────────────────────┐                  
│    Spark Connect + Jupyter│                  
│                           │                  
│ - Connect server (:15002) │                  
│ - Jupyter Lab (:8888)     │                  
│                           │                  
└─────────────┬─────────────┘                 
              │                                              │
              │\                                            /│
              │ \                                          / │
              │  \          ┌─────────────────┐          /  │
              │   \         │     Polaris     │         /   │
              │    \        │   REST Catalog  │        /    │
              │     └──────▶│   (port 8181)   │◀──────┘     │
              │             └────────┬────────┘             │
              │                      │                      │
              └──────────────────────┼──────────────────────┘
                                     │
                                     ▼
              ┌───────────────────────────────────────┐
              │         RustFS (S3-compatible)        │
              │         (ports 9000/9001)             │
              │      - Bucket: warehouse              │
              │      - Parquet data files             │
              │      - Metadata files                 │
              └───────────────────────────────────────┘

All table data stored in: RustFS s3://warehouse/
All metadata managed by: Polaris REST catalog
A single Spark Connect server runs in the Jupyter container; notebooks connect as thin clients
```


## Testing Notebooks

An automated test suite is available to validate all notebooks. See [TESTING.md](TESTING.md) for instructions.

```bash
pip install -r requirements-test.txt
pytest test_notebooks.py -v
```

## Additional Resources

- [Apache Iceberg Documentation](https://iceberg.apache.org/)
- [Polaris Catalog Documentation](https://github.com/apache/polaris)

## Notes

- All services are configured to communicate via Docker's internal network (`iceberg-net`)
- The Jupyter notebook is configured without password for ease of use (not recommended for production)
- Polaris uses a default root password `admin123` (change for production use) 
- Polaris is also set up with "in-memory" persistence, in production this should be a permanent store

## Support

If you encounter issues:
1. Check the troubleshooting section above
2. Review service logs: `docker compose logs [service-name]`
3. Ensure your Docker has sufficient resources allocated
4. Try rebuilding: `docker compose up -d --build`

## License
Licensed under the [Apache 2.0 license](http://www.apache.org/licenses/LICENSE-2.0).