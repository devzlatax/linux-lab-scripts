pipeline {
    agent { label 'built-in' }

    environment {
        PACKAGE_NAME    = 'count-files'
        PACKAGE_VERSION = '1.0'
        FULL_VERSION    = "${PACKAGE_VERSION}-${BUILD_NUMBER}"
        REPO_DIR        = '/var/jenkins_home/repo'
        GIT_REPO        = 'github.com/devzlatax/linux-lab-scripts.git'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                sh 'ls -la'
                script {
                    currentBuild.displayName = "#${BUILD_NUMBER} v${FULL_VERSION}"
                }
            }
        }

        stage('ShellCheck') {
            agent {
                docker {
                    image 'koalaman/shellcheck-alpine:stable'
                    reuseNode true
                }
            }
            steps {
                sh 'shellcheck -f gcc count_files.sh > shellcheck-report.txt || true'
                sh 'cat shellcheck-report.txt'
                sh 'shellcheck -S error count_files.sh'
            }
        }

        stage('Test Script') {
            steps {
                sh 'chmod +x count_files.sh'
                sh 'bash -n count_files.sh'
                sh './count_files.sh'
            }
        }

        stage('Build') {
            failFast true
            parallel {
                stage('Build RPM') {
                    agent {
                        docker {
                            image 'fedora:latest'
                            args '-u root'
                            reuseNode true
                        }
                    }
                    steps {
                        sh '''
                            export HOME=/root
                            dnf install -y rpm-build rpmdevtools
                            rpmdev-setuptree
                            mkdir -p ~/rpmbuild/SOURCES/${PACKAGE_NAME}-${PACKAGE_VERSION}
                            cp count_files.sh ~/rpmbuild/SOURCES/${PACKAGE_NAME}-${PACKAGE_VERSION}/
                            cd ~/rpmbuild/SOURCES
                            tar czvf ${PACKAGE_NAME}-${PACKAGE_VERSION}.tar.gz ${PACKAGE_NAME}-${PACKAGE_VERSION}
                            cp ${WORKSPACE}/packaging/rpm/count-files.spec ~/rpmbuild/SPECS/
                            sed -i "s/^Version:.*/Version:        ${PACKAGE_VERSION}/; s/^Release:.*/Release:        ${BUILD_NUMBER}%{?dist}/" ~/rpmbuild/SPECS/count-files.spec
                            rpmbuild -ba ~/rpmbuild/SPECS/count-files.spec
                            cp ~/rpmbuild/RPMS/noarch/*.rpm ${WORKSPACE}/
                            chown 1000:1000 ${WORKSPACE}/*.rpm
                        '''
                    }
                }

                stage('Build DEB') {
                    agent {
                        docker {
                            image 'ubuntu:latest'
                            args '-u root'
                            reuseNode true
                        }
                    }
                    steps {
                        sh '''
                            export DEBIAN_FRONTEND=noninteractive
                            apt-get update
                            apt-get install -y build-essential debhelper
                            rm -rf build
                            mkdir -p build/${PACKAGE_NAME}-${PACKAGE_VERSION}
                            cp count_files.sh count-files.conf build/${PACKAGE_NAME}-${PACKAGE_VERSION}/
                            cp -r packaging/deb/debian build/${PACKAGE_NAME}-${PACKAGE_VERSION}/
                            cd build/${PACKAGE_NAME}-${PACKAGE_VERSION}
                            sed -i "1s/(.*)/(${FULL_VERSION})/" debian/changelog
                            dpkg-buildpackage -us -uc -b
                            cp ../*.deb ${WORKSPACE}/
                            chown -R 1000:1000 ${WORKSPACE}/build ${WORKSPACE}/*.deb
                        '''
                    }
                }
            }
        }


        stage('Test') {
            failFast true
            parallel {
                stage('Test RPM Installation') {
                    agent {
                        docker {
                            image 'oraclelinux:8'
                            args '-u root'
                            reuseNode true
                        }
                    }
                    steps {
                        sh '''
                            rpm -ivh ${PACKAGE_NAME}-*.rpm
                            count_files
                            rpm -e ${PACKAGE_NAME}
                        '''
                    }
                }

                stage('Test DEB Installation') {
                    agent {
                        docker {
                            image 'ubuntu:latest'
                            args '-u root'
                            reuseNode true
                        }
                    }
                    steps {
                        sh '''
                            dpkg -i ${PACKAGE_NAME}_*.deb || apt-get install -f -y
                            count_files
                            apt-get remove -y ${PACKAGE_NAME}
                        '''
                    }
                }
            }
        }

        stage('Publish') {
            parallel {
                stage('Publish RPM') {
                    agent {
                        docker {
                            image 'fedora:latest'
                            args '-u root'
                            reuseNode true
                        }
                    }
                    steps {
                        sh '''
                            dnf install -y createrepo_c
                            mkdir -p ${REPO_DIR}/rpm
                            cp ${PACKAGE_NAME}-*.rpm ${REPO_DIR}/rpm/
                            createrepo_c --update ${REPO_DIR}/rpm
                        '''
                    }
                }

                stage('Publish DEB') {
                    agent {
                        docker {
                            image 'ubuntu:latest'
                            args '-u root'
                            reuseNode true
                        }
                    }
                    steps {
                        sh '''
                            export DEBIAN_FRONTEND=noninteractive
                            apt-get update
                            apt-get install -y apt-utils
                            mkdir -p ${REPO_DIR}/deb
                            cp ${PACKAGE_NAME}_*.deb ${REPO_DIR}/deb/
                            cd ${REPO_DIR}/deb
                            apt-ftparchive packages . > Packages
                            gzip -kf Packages
                            apt-ftparchive release . > Release
                        '''
                    }
                }
            }
        }

        stage('Tag Release') {
            steps {
                withCredentials([usernamePassword(credentialsId: 'github-creds',
                                                  usernameVariable: 'GIT_USER',
                                                  passwordVariable: 'GIT_TOKEN')]) {
                    sh '''
                        git config user.name "Jenkins"
                        git config user.email "jenkins@localhost"
                        git tag -a jenkins-v${FULL_VERSION} -m "Jenkins build ${BUILD_NUMBER}"
                        git push https://${GIT_USER}:${GIT_TOKEN}@${GIT_REPO} jenkins-v${FULL_VERSION}
                    '''
                }
            }
        }
    }

    post {
        success {
            archiveArtifacts artifacts: '*.rpm, *.deb, shellcheck-report.txt'
            echo 'Build completed successfully!'
            emailext(
                to: '$DEFAULT_RECIPIENTS',
                subject: "SUCCESS: ${env.JOB_NAME} #${env.BUILD_NUMBER} v${env.FULL_VERSION}",
                body: """Build ${env.BUILD_NUMBER} completed successfully.

Package version: ${env.FULL_VERSION}
Build: ${env.BUILD_URL}
Artifacts: ${env.BUILD_URL}artifact/
Repository: https://localhost/repo/"""
            )
        }
        failure {
            echo 'Build failed!'
            emailext(
                to: '$DEFAULT_RECIPIENTS',
                subject: "FAILURE: ${env.JOB_NAME} #${env.BUILD_NUMBER}",
                body: """Build ${env.BUILD_NUMBER} failed.

Console: ${env.BUILD_URL}console""",
                attachLog: true
            )
        }
        cleanup {
            cleanWs()
        }
    }
}
