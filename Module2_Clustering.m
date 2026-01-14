classdef Module2_Clustering < handle
    %MODULE2_CLUSTERING DBSCAN 클러스터링 모듈
    %   - DBSCAN 알고리즘으로 인접 detection 병합
    %   - 클러스터별 평균 위치/속도 계산
    %   - MeasurementNoise 처리
    
    properties
        dbscanEpsilon   % DBSCAN 거리 임계값 (m)
        dbscanMinPts    % 최소 포인트 수
        totalMerged     % 누적 병합 개수 (디버깅용)
    end
    
    methods
        %% 생성자
        function obj = Module2_Clustering()
            fprintf('🔧 [Module 2] 클러스터링 모듈 초기화 중...\n');
            
            % DBSCAN 파라미터 설정
            obj.dbscanEpsilon = 1.0;  % 1m 이내를 같은 객체로 간주
            obj.dbscanMinPts = 1;     % 최소 포인트 수
            obj.totalMerged = 0;
            
            fprintf('✅ [Module 2] 클러스터링 모듈 초기화 완료\n');
            fprintf('   - DBSCAN Epsilon: %.2f m\n', obj.dbscanEpsilon);
            fprintf('   - DBSCAN MinPts: %d\n\n', obj.dbscanMinPts);
        end
        
        %% 메인 처리 함수
        function [clusteredDetections, preCount, postCount, mergedCount] = process(obj, detections, currentTime)
            preCount = numel(detections);
            
            % 빈 데이터 처리
            if isempty(detections)
                clusteredDetections = {};
                postCount = 0;
                mergedCount = 0;
                return;
            end
            
            % DBSCAN 클러스터링 실행
            clusteredDetections = obj.dbscanClustering(detections, currentTime);
            postCount = numel(clusteredDetections);
            mergedCount = preCount - postCount;
            
            % 통계 업데이트
            obj.totalMerged = obj.totalMerged + mergedCount;
        end
        
        %% DBSCAN 클러스터링 로직
        function mergedDetections = dbscanClustering(obj, detections, currentTime)
            % 1) 좌표 추출
            positions = cellfun(@(d) d.Measurement(1:3)', detections, 'UniformOutput', false);
            positions = cell2mat(positions);
            
            % 2) DBSCAN 실행
            idx = dbscan(positions, obj.dbscanEpsilon, obj.dbscanMinPts);
            
            % 3) 클러스터별로 병합
            clusterIDs = unique(idx(idx > 0));  % 노이즈(-1) 제외
            mergedDetections = cell(numel(clusterIDs), 1);
            
            for i = 1:numel(clusterIDs)
                cID = clusterIDs(i);
                clusterMask = (idx == cID);
                clusterDets = detections(clusterMask);
                clusterPositions = positions(clusterMask, :);
                
                % 4) 평균 위치 계산
                avgPosition = mean(clusterPositions, 1);
                
                % 5) 평균 속도 계산 (속도 성분이 있는 경우)
                hasVel = cellfun(@(d) numel(d.Measurement) >= 6, clusterDets);
                if any(hasVel)
                    velocities = cellfun(@(d) d.Measurement(4:6)', ...
                        clusterDets(hasVel), 'UniformOutput', false);
                    avgVelocity = mean(cell2mat(velocities), 1);
                    mergedMeasurement = [avgPosition'; avgVelocity'];
                else
                    mergedMeasurement = avgPosition';
                end
                
                % 6) MeasurementNoise 크기 맞추기
                originalNoise = clusterDets{1}.MeasurementNoise;
                
                if numel(mergedMeasurement) == 6
                    % [x, y, z, vx, vy, vz] 6x6 공분산 행렬
                    if size(originalNoise, 1) >= 6
                        measNoise6x6 = originalNoise(1:6, 1:6);
                    else
                        % 기본값: 위치 0.5m, 속도 0.3m/s 표준편차
                        measNoise6x6 = diag([0.5, 0.5, 0.3, 0.3, 0.3, 0.3].^2);
                    end
                else
                    % [x, y, z] 3x3 공분산 행렬
                    if size(originalNoise, 1) >= 3
                        measNoise6x6 = originalNoise(1:3, 1:3);
                    else
                        measNoise6x6 = diag([0.5, 0.5, 0.3].^2);
                    end
                end
                
                % 7) 병합된 detection 생성
                mergedDetections{i} = objectDetection(currentTime, mergedMeasurement, ...
                    'MeasurementNoise', measNoise6x6);
            end
        end
        
        %% 파라미터 설정 함수
        function setParameters(obj, epsilon, minPts)
            obj.dbscanEpsilon = epsilon;
            obj.dbscanMinPts = minPts;
            fprintf('[Module 2] 파라미터 업데이트: Epsilon=%.2f, MinPts=%d\n', ...
                epsilon, minPts);
        end
    end
end
