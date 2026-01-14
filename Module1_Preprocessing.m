classdef Module1_Preprocessing < handle
    %MODULE1_PREPROCESSING 레이더 데이터 수신 및 전처리 모듈
    %   - IWR6843ISK 센서 초기화
    %   - 실시간 데이터 수신
    %   - 속도/거리/높이/Boundary Box 필터링
    
    properties
        rdr                 % mmWaveRadar 객체
        minSpeedThreshold   % 최소 속도 임계값 (m/s)
        maxRange           % 최대 거리 (m)
        boundaryBox        % 3D Boundary Box 구조체
    end
    
    methods
        %% 생성자
        function obj = Module1_Preprocessing(cfgFile, configPort, dataPort)
            fprintf('🔧 [Module 1] 전처리 모듈 초기화 중...\n');
            
            % CFG 파일 확인
            if ~exist(cfgFile, 'file')
                error('CFG 파일을 찾을 수 없습니다: %s', cfgFile);
            end
            
            % mmWaveRadar 객체 생성
            try
                obj.rdr = mmWaveRadar("TI IWR6843ISK", ...
                    'ConfigPort', configPort, ...
                    'DataPort', dataPort, ...
                    ConfigFile = cfgFile, ...
                    ReadMode = "latest", ...
                    DetectionCoordinates = "Sensor rectangular", ...
                    EnableDopplerGroups = true, ...
                    EnableRangeGroups = false);
                
                fprintf('✅ [Module 1] 센서 초기화 완료\n');
            catch ME
                fprintf(2, '\n❌ [Module 1] 센서 초기화 실패: %s\n', ME.message);
                fprintf(2, 'ℹ️  다음을 확인하세요:\n');
                fprintf(2, '    1) xwr68xx_mmw_demo 펌웨어 플래시\n');
                fprintf(2, '    2) ConfigPort=%s / DataPort=%s 매핑 확인\n', configPort, dataPort);
                fprintf(2, '    3) 포트 점유 프로그램 종료\n');
                fprintf(2, '    4) Functional Mode 점퍼 + 전원 재인가\n');
                rethrow(ME);
            end
            
            % 필터링 파라미터 초기화
            obj.minSpeedThreshold = 0.2;  % m/s
            obj.maxRange = 12;            % m
            obj.boundaryBox = struct(...
                'xMin', -2, 'xMax', 2, ...
                'yMin', 0.5, 'yMax', 8, ...
                'zMin', 0, 'zMax', 2.5);
            
            fprintf('✅ [Module 1] 전처리 파라미터 설정 완료\n');
            fprintf('   - 속도 임계값: %.2f m/s\n', obj.minSpeedThreshold);
            fprintf('   - 최대 거리: %.1f m\n', obj.maxRange);
            fprintf('   - Boundary Box: X[%.1f,%.1f] Y[%.1f,%.1f] Z[%.1f,%.1f]\n\n', ...
                obj.boundaryBox.xMin, obj.boundaryBox.xMax, ...
                obj.boundaryBox.yMin, obj.boundaryBox.yMax, ...
                obj.boundaryBox.zMin, obj.boundaryBox.zMax);
        end
        
        %% 메인 처리 함수
        function [filteredDetections, rawCount, filteredCount, rawPositions, dynamicPositions] = process(obj)
            % 센서에서 데이터 읽기
            [detections, ~] = obj.rdr();
            rawCount = numel(detections);
            
            % 빈 프레임 처리
            if isempty(detections)
                filteredDetections = {};
                filteredCount = 0;
                rawPositions = [];
                dynamicPositions = [];
                return;
            end
            
            % 좌표 추출
            meas_sizes = cellfun(@(d) numel(d.Measurement), detections);
            x_all = cellfun(@(d) d.Measurement(1), detections);
            y_all = cellfun(@(d) d.Measurement(2), detections);
            z_all = cellfun(@(d) d.Measurement(3), detections);
            rawPositions = [x_all, y_all, z_all];
            
            % 속도 계산
            has_vel = meas_sizes >= 6;
            vel_magnitudes = zeros(size(detections));
            if any(has_vel)
                vel_magnitudes(has_vel) = cellfun(@(d) norm(d.Measurement(4:6)), ...
                    detections(has_vel));
            end
            
            % 동적 객체 판정 (속도 필터)
            isDynamic = true(size(detections));
            if any(has_vel)
                isDynamic = vel_magnitudes > obj.minSpeedThreshold;
            end
            
            % 거리 필터
            ranges = sqrt(x_all.^2 + y_all.^2 + z_all.^2);
            isDynamic = isDynamic & (ranges <= obj.maxRange);
            
            % 높이 필터
            isValidHeight = (z_all >= obj.boundaryBox.zMin) & ...
                           (z_all <= obj.boundaryBox.zMax);
            isDynamic = isDynamic & isValidHeight;
            
            % Boundary Box 필터 (X, Y 범위)
            isInBoundary = (x_all >= obj.boundaryBox.xMin) & ...
                          (x_all <= obj.boundaryBox.xMax) & ...
                          (y_all >= obj.boundaryBox.yMin) & ...
                          (y_all <= obj.boundaryBox.yMax);
            isDynamic = isDynamic & isInBoundary;
            
            % 필터링된 detection 반환
            filteredDetections = detections(isDynamic);
            filteredCount = numel(filteredDetections);
            
            % 동적 객체 좌표 (시각화용)
            if any(isDynamic)
                dynamicPositions = [x_all(isDynamic), y_all(isDynamic), z_all(isDynamic)];
            else
                dynamicPositions = [];
            end
        end
        
        %% 소멸자
        function delete(obj)
            try
                if ~isempty(obj.rdr)
                    sensorStop(obj.rdr);
                    clear obj.rdr;
                end
                fprintf('🛑 [Module 1] 센서 정지 완료\n');
            catch
                warning('[Module 1] 센서 정지 실패');
            end
        end
    end
end
