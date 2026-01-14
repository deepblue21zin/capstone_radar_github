classdef Module3_Tracking < handle
    %MODULE3_TRACKING 칼만 필터 기반 객체 추적 모듈
    %   - MATLAB JPDA 트래커 관리
    %   - 칼만 필터 상태 추정
    %   - Track 생성/삭제 로직
    
    properties
        tracker             % trackerJPDA 객체
        isInitialized       % 초기화 플래그
        previousTime        % 이전 시간 (단조 증가 보장)
        frameCount          % 프레임 카운터
    end
    
    methods
        %% 생성자
        function obj = Module3_Tracking()
            fprintf('🔧 [Module 3] 트래킹 모듈 초기화 중...\n');
            
            % JPDA 트래커 초기화 (최적화된 파라미터)
            obj.tracker = trackerJPDA('FilterInitializationFcn', @initcvekf, ...
                'AssignmentThreshold', [50 100], ...    % 더 엄격한 연관
                'ConfirmationThreshold', [3 4], ...     % False positive 감소
                'DeletionThreshold', [5 5], ...         % 트랙 유지 증가
                'MaxNumTracks', 20, ...
                'TrackLogic', 'History', ...            % 히스토리 기반
                'OOSMHandling', 'Neglect');
            
            obj.isInitialized = false;
            obj.previousTime = 0;
            obj.frameCount = 0;
            
            fprintf('✅ [Module 3] 트래킹 모듈 초기화 완료\n');
            fprintf('   - Assignment Threshold: [50 100]\n');
            fprintf('   - Confirmation Threshold: [3 4]\n');
            fprintf('   - Deletion Threshold: [5 5]\n');
            fprintf('   - Max Tracks: 20\n\n');
        end
        
        %% 메인 처리 함수
        function [tracks, numTracks] = process(obj, detections, currentTime)
            % 시간 단조 증가 보장
            if currentTime <= obj.previousTime
                currentTime = obj.previousTime + 0.01;
            end
            
            % 트래커 실행
            if obj.isInitialized
                tracks = obj.tracker(detections, currentTime);
                obj.previousTime = currentTime;
                obj.frameCount = obj.frameCount + 1;
            else
                if ~isempty(detections)
                    % 첫 프레임에서 초기화
                    tracks = obj.tracker(detections, currentTime);
                    obj.isInitialized = true;
                    obj.previousTime = currentTime;
                    obj.frameCount = obj.frameCount + 1;
                else
                    % 빈 프레임
                    tracks = objectTrack.empty(0, 1);
                end
            end
            
            numTracks = numel(tracks);
        end
        
        %% 트래커 리셋
        function reset(obj)
            release(obj.tracker);
            obj.isInitialized = false;
            obj.previousTime = 0;
            obj.frameCount = 0;
            fprintf('[Module 3] 트래커 리셋 완료\n');
        end
        
        %% 파라미터 업데이트
        function setParameters(obj, assignThresh, confirmThresh, deleteThresh)
            % 트래커 재생성 필요
            release(obj.tracker);
            
            obj.tracker = trackerJPDA('FilterInitializationFcn', @initcvekf, ...
                'AssignmentThreshold', assignThresh, ...
                'ConfirmationThreshold', confirmThresh, ...
                'DeletionThreshold', deleteThresh, ...
                'MaxNumTracks', 20, ...
                'TrackLogic', 'History', ...
                'OOSMHandling', 'Neglect');
            
            obj.isInitialized = false;
            obj.previousTime = 0;
            
            fprintf('[Module 3] 트래커 파라미터 업데이트:\n');
            fprintf('   - Assignment: [%d %d]\n', assignThresh(1), assignThresh(2));
            fprintf('   - Confirmation: [%d %d]\n', confirmThresh(1), confirmThresh(2));
            fprintf('   - Deletion: [%d %d]\n', deleteThresh(1), deleteThresh(2));
        end
    end
end
