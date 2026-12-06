param(
    [Parameter(Mandatory = $true, Position = 0)]
    [ValidateSet("status", "start", "stop")]
    [string]$Action,

    [Parameter(Position = 1)]
    [ValidateSet("dev", "prod", "all")]
    [string]$Environment = "all",

    [string]$Profile = $(if ($env:AWS_PROFILE) { $env:AWS_PROFILE } else { "base-user" }),
    [string]$Region = $(if ($env:AWS_REGION) { $env:AWS_REGION } else { "ap-northeast-1" }),
    [switch]$WithBastion
)

$ErrorActionPreference = "Stop"
$Project = "my-bookmark"
$Envs = if ($Environment -eq "all") { @("dev", "prod") } else { @($Environment) }

function Invoke-Aws {
    param([string[]]$ArgsList)
    $result = & aws --profile $Profile --region $Region @ArgsList
    if ($LASTEXITCODE -ne 0) {
        throw "AWS CLI command failed: aws $($ArgsList -join ' ')"
    }
    return $result
}

function Get-BastionInfo {
    param([string]$EnvName)
    $raw = & aws --profile $Profile --region $Region ec2 describe-instances `
        --filters "Name=tag:Name,Values=$Project-$EnvName-bastion" "Name=instance-state-name,Values=pending,running,stopping,stopped" `
        --query "Reservations[0].Instances[0].[InstanceId,State.Name]" `
        --output text 2>$null
    if (-not $raw) { return @("None", "None") }
    return ($raw -split "\s+")
}

foreach ($envName in $Envs) {
    $cluster = "$Project-$envName-cluster"
    $service = "$Project-$envName-server-svc"
    $dbId = "$Project-$envName-mysql"
    $targetCount = if ($envName -eq "prod") { 2 } else { 1 }

    if ($Action -eq "status") {
        $ecsRaw = & aws --profile $Profile --region $Region ecs describe-services `
            --cluster $cluster --services $service `
            --query "services[0].[desiredCount,runningCount,pendingCount,status]" --output text 2>$null
        $rdsStatus = & aws --profile $Profile --region $Region rds describe-db-instances `
            --db-instance-identifier $dbId --query "DBInstances[0].DBInstanceStatus" --output text 2>$null
        $bastion = Get-BastionInfo -EnvName $envName

        $ecsParts = if ($ecsRaw) { $ecsRaw -split "\s+" } else { @("N/A", "N/A", "N/A", "NOT_FOUND") }
        Write-Host "=== Environment: $envName ($Region, profile=$Profile) ==="
        Write-Host "  ECS     : $service -> status=$($ecsParts[3]), desired=$($ecsParts[0]), running=$($ecsParts[1]), pending=$($ecsParts[2])"
        Write-Host "  RDS     : $dbId -> status=$rdsStatus"
        Write-Host "  Bastion : $($bastion[0]) -> state=$($bastion[1])"
    }
    elseif ($Action -eq "start") {
        Write-Host ">>> Starting [$envName]..."
        $rdsStatus = Invoke-Aws @("rds", "describe-db-instances", "--db-instance-identifier", $dbId, "--query", "DBInstances[0].DBInstanceStatus", "--output", "text")
        if ($rdsStatus -eq "stopped") {
            Write-Host "  Starting RDS $dbId..."
            Invoke-Aws @("rds", "start-db-instance", "--db-instance-identifier", $dbId) | Out-Null
            Write-Host "  Waiting for RDS $dbId to become available..."
            Invoke-Aws @("rds", "wait", "db-instance-available", "--db-instance-identifier", $dbId) | Out-Null
        }
        elseif ($rdsStatus -ne "available") {
            Write-Host "  RDS $dbId is '$rdsStatus', waiting until available..."
            Invoke-Aws @("rds", "wait", "db-instance-available", "--db-instance-identifier", $dbId) | Out-Null
        }
        else {
            Write-Host "  RDS $dbId is already available."
        }

        Write-Host "  Scaling ECS $service to desiredCount=$targetCount..."
        Invoke-Aws @("ecs", "update-service", "--cluster", $cluster, "--service", $service, "--desired-count", "$targetCount") | Out-Null

        if ($WithBastion) {
            $bastion = Get-BastionInfo -EnvName $envName
            if ($bastion[0] -ne "None" -and $bastion[1] -eq "stopped") {
                Write-Host "  Starting Bastion $($bastion[0])..."
                Invoke-Aws @("ec2", "start-instances", "--instance-ids", $bastion[0]) | Out-Null
            }
            else {
                Write-Host "  Bastion $($bastion[0]) state=$($bastion[1]) (no action needed)."
            }
        }
        Write-Host "<<< Start triggered for [$envName]."
    }
    elseif ($Action -eq "stop") {
        Write-Host ">>> Stopping [$envName]..."
        Write-Host "  Scaling ECS $service to desiredCount=0..."
        Invoke-Aws @("ecs", "update-service", "--cluster", $cluster, "--service", $service, "--desired-count", "0") | Out-Null

        $rdsStatus = Invoke-Aws @("rds", "describe-db-instances", "--db-instance-identifier", $dbId, "--query", "DBInstances[0].DBInstanceStatus", "--output", "text")
        if ($rdsStatus -eq "available") {
            Write-Host "  Stopping RDS $dbId..."
            Invoke-Aws @("rds", "stop-db-instance", "--db-instance-identifier", $dbId) | Out-Null
        }
        else {
            Write-Host "  RDS $dbId state='$rdsStatus' (skip stop)."
        }

        $bastion = Get-BastionInfo -EnvName $envName
        if ($bastion[0] -ne "None" -and $bastion[1] -eq "running") {
            Write-Host "  Stopping Bastion $($bastion[0])..."
            Invoke-Aws @("ec2", "stop-instances", "--instance-ids", $bastion[0]) | Out-Null
        }
        else {
            Write-Host "  Bastion $($bastion[0]) state='$($bastion[1])' (skip stop)."
        }
        Write-Host "<<< Stop triggered for [$envName]."
    }
}
