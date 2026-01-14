%% MAIN.M - 모듈화된 레이더 추적 시스템
% 3개 모듈을 통합하여 실시간 객체 추적 및 시각화

clc; clear; close all;

%% ========== 1. 설정 ==========
fprintf('🚀 모듈화된 레이더 추적 시스템 시작\n');
fprintf('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n\n');

% CFG 파일 경로
cfgFile = fullfile(pwd, 'tracking_config_default.cfg');

% 포트 설정
configPort = 'COM13';
dataPort   = 'COM14';

% 실행 시간
stopTime = 90;  % 초

%% ========== 2. 모듈 초기화 ==========
try
    % Module 1: 전처리 (센서 초기화 포함)
    module1 = Module1_Preprocessing(cfgFile, configPort, dataPort);
    
    % Module 2: 클러스터링
    module2 = Module2_Clustering();
    
    % Module 3: 트래킹
    module3 = Module3_Tracking();
    
    fprintf('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n');
    fprintf('✅ 모든 모듈 초기화 완료!\n\n');
catch ME
    fprintf(2, '❌ 모듈 초기화 실패: %s\n', ME.message);
    return;
end

%% ========== 3. 시각화 초기화 ==========
fprintf('🎨 시각화 환경 설정 중...\n');

% Figure 생성
fig = figure('Name', 'Modular IWR6843 Real-Time Tracking System', ...
    'Position', [100 100 1400 900], ...
    'Color', [0.05 0.05 0.15], ...
    'Renderer', 'opengl');

ax = axes('Parent', fig);
axis(ax, 'equal'); grid(ax, 'on');
set(ax, 'Color', [0.08 0.08 0.18], ...
    'GridColor', [0.2 0.2 0.3], ...
    'GridAlpha', 0.6, ...
    'LineWidth', 1.5);
xlabel(ax, 'X Distance (m)', 'FontSize', 14, 'Color', 'w', 'FontWeight', 'bold');
ylabel(ax, 'Y Distance (m)', 'FontSize', 14, 'Color', 'w', 'FontWeight', 'bold');
zlabel(ax, 'Z Distance (m)', 'FontSize', 14, 'Color', 'w', 'FontWeight', 'bold');
set(ax, 'XColor', 'w', 'YColor', 'w', 'ZColor', 'w', 'FontSize', 12);
xlim(ax, [-5 5]); ylim(ax, [0 10]); zlim(ax, [0 5]);
view(ax, 3);
hold(ax, 'on');

% 레이더 위치 표시
plot(ax, 0, 0, 'p', 'MarkerSize', 20, 'MarkerFaceColor', [1 0.3 0.3], ...
    'MarkerEdgeColor', 'w', 'LineWidth', 2);
text(ax, 0, -0.5, 0, 'RADAR', 'Color', 'w', 'FontSize', 10, ...
    'HorizontalAlignment', 'center', 'FontWeight', 'bold');

% 거리 원 그리기
for r = [3, 6, 9]
    theta = linspace(0, pi, 100);
    plot(ax, r*sin(theta), r*cos(theta), ':', 'Color', [0.3 0.3 0.4], 'LineWidth', 1);
end

% Boundary Box 그리기
xMin_bb = module1.boundaryBox.xMin;
xMax_bb = module1.boundaryBox.xMax;
yMin_bb = module1.boundaryBox.yMin;
yMax_bb = module1.boundaryBox.yMax;
zMin_bb = module1.boundaryBox.zMin;
zMax_bb = module1.boundaryBox.zMax;

boxVertices = [
    xMin_bb, yMin_bb, zMin_bb;
    xMax_bb, yMin_bb, zMin_bb;
    xMax_bb, yMax_bb, zMin_bb;
    xMin_bb, yMax_bb, zMin_bb;
    xMin_bb, yMin_bb, zMax_bb;
    xMax_bb, yMin_bb, zMax_bb;
    xMax_bb, yMax_bb, zMax_bb;
    xMin_bb, yMax_bb, zMax_bb
];
boxFaces = [
    1 2 3 4; 5 6 7 8; 1 2 6 5; 2 3 7 6; 3 4 8 7; 4 1 5 8
];
patch(ax, 'Vertices', boxVertices, 'Faces', boxFaces, ...
      'FaceColor', [0.5 0 0.5], 'FaceAlpha', 0.05, ...
      'EdgeColor', [0.5 0 0.5], 'LineWidth', 1.5, ...
      'DisplayName', 'Tracking Boundary');

% 타이틀
title_obj = title(ax, 'System Running...', ...
    'FontSize', 16, 'Color', [0.3 1 1], 'FontWeight', 'bold');

% 그래픽 객체 초기화
h_rawPoints = scatter3(ax, [], [], [], 30, [0.5 0.5 0.5], '.', 'MarkerEdgeAlpha', 0.3);
h_dynamicPoints = scatter3(ax, [], [], [], 60, [0 1 1], 'o', ...
    'LineWidth', 1.5, 'MarkerEdgeColor', [0 1 1], 'MarkerFaceColor', 'none');

% 트랙 그래픽 저장용
trackBoxes = containers.Map('KeyType', 'double', 'ValueType', 'any');
trackTexts = containers.Map('KeyType', 'double', 'ValueType', 'any');
trackArrows = containers.Map('KeyType', 'double', 'ValueType', 'any');
trajectoryLines = containers.Map('KeyType', 'double', 'ValueType', 'any');
trackHistory = containers.Map('KeyType', 'double', 'ValueType', 'any');

% 궤적 길이
maxTrajectoryLength = 100;

% 색상 팔레트
colorPalette = [
    0.0, 1.0, 1.0;  % Cyan
    1.0, 0.0, 1.0;  % Magenta
    1.0, 1.0, 0.0;  % Yellow
    0.0, 1.0, 0.0;  % Green
    1.0, 0.5, 0.0;  % Orange
    0.5, 0.0, 1.0;  % Purple
    1.0, 0.0, 0.0;  % Red
    0.0, 0.5, 1.0;  % Sky Blue
];

fprintf('✅ 시각화 환경 설정 완료\n\n');
fprintf('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n');
fprintf('▶️  시스템 실행 시작\n');
fprintf('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n\n');

%% ========== 4. 메인 루프 ==========
tic; loopStartTime = tic;

while toc(loopStartTime) < stopTime
    currentTime = toc(loopStartTime);
    
    try
        %% ===== Module 1: 전처리 =====
        [filteredDetections, rawCount, filteredCount, rawPositions, dynamicPositions] = ...
            module1.process();
        
        % 시각화: 원본 포인트
        if ~isempty(rawPositions)
            set(h_rawPoints, 'XData', rawPositions(:,1), ...
                'YData', rawPositions(:,2), 'ZData', rawPositions(:,3));
        else
            set(h_rawPoints, 'XData', [], 'YData', [], 'ZData', []);
        end
        
        % 시각화: 동적 포인트
        if ~isempty(dynamicPositions)
            set(h_dynamicPoints, 'XData', dynamicPositions(:,1), ...
                'YData', dynamicPositions(:,2), 'ZData', dynamicPositions(:,3));
        else
            set(h_dynamicPoints, 'XData', [], 'YData', [], 'ZData', []);
        end
        
        %% ===== Module 2: 클러스터링 =====
        [clusteredDetections, preClusterCount, postClusterCount, mergedCount] = ...
            module2.process(filteredDetections, currentTime);
        
        %% ===== Module 3: 트래킹 =====
        [tracks, numTracks] = module3.process(clusteredDetections, currentTime);
        
    catch ME
        fprintf(2, '⚠️  프레임 처리 오류: %s\n', ME.message);
        continue;
    end
    
    %% ===== 트랙 시각화 =====
    currentTrackIDs = [];
    if ~isempty(tracks)
        currentTrackIDs = [tracks.TrackID];
    end
    
    % 오래된 그래픽 객체 제거
    allTrackIDs_graphic = cell2mat(keys(trackBoxes));
    for tid = allTrackIDs_graphic
        if ~ismember(tid, currentTrackIDs)
            if isKey(trackBoxes, tid), delete(trackBoxes(tid)); remove(trackBoxes, tid); end
            if isKey(trackTexts, tid), delete(trackTexts(tid)); remove(trackTexts, tid); end
            if isKey(trackArrows, tid), delete(trackArrows(tid)); remove(trackArrows, tid); end
            if isKey(trajectoryLines, tid), delete(trajectoryLines(tid)); remove(trajectoryLines, tid); end
            if isKey(trackHistory, tid), remove(trackHistory, tid); end
        end
    end
    
    % 각 트랙 그리기
    for i = 1:numel(tracks)
        t = tracks(i);
        trackID = t.TrackID;
        
        % 위치 추출
        x_pos = t.State(1);
        y_pos = t.State(3);
        z_pos = t.State(5);
        
        % 속도 추출
        if numel(t.State) >= 6
            vx = t.State(2); vy = t.State(4); vz = t.State(6);
            speed = sqrt(vx^2 + vy^2 + vz^2);
        else
            vx = 0; vy = 0; vz = 0; speed = 0;
        end
        
        % 색상 선택
        colorIdx = mod(trackID - 1, size(colorPalette, 1)) + 1;
        objColor = colorPalette(colorIdx, :);
        
        % 3D 박스 그리기
        boxSize_xy = 0.6; boxHeight = 1.8;
        boxVertices_track = [
            x_pos - boxSize_xy/2, y_pos - boxSize_xy/2, z_pos - boxHeight/2;
            x_pos + boxSize_xy/2, y_pos - boxSize_xy/2, z_pos - boxHeight/2;
            x_pos + boxSize_xy/2, y_pos + boxSize_xy/2, z_pos - boxHeight/2;
            x_pos - boxSize_xy/2, y_pos + boxSize_xy/2, z_pos - boxHeight/2;
            x_pos - boxSize_xy/2, y_pos - boxSize_xy/2, z_pos + boxHeight/2;
            x_pos + boxSize_xy/2, y_pos - boxSize_xy/2, z_pos + boxHeight/2;
            x_pos + boxSize_xy/2, y_pos + boxSize_xy/2, z_pos + boxHeight/2;
            x_pos - boxSize_xy/2, y_pos + boxSize_xy/2, z_pos + boxHeight/2
        ];
        
        if isKey(trackBoxes, trackID)
            set(trackBoxes(trackID), 'Vertices', boxVertices_track);
        else
            hBox = patch(ax, 'Vertices', boxVertices_track, 'Faces', boxFaces, ...
                         'EdgeColor', objColor, 'LineWidth', 3, ...
                         'FaceAlpha', 0.1, 'FaceColor', objColor);
            trackBoxes(trackID) = hBox;
        end
        
        % ID 텍스트 (좌표 포함)
        labelText = sprintf('ID: %d\n(%.2f, %.2f, %.2f)\n%.2f m/s', ...
                            trackID, x_pos, y_pos, z_pos, speed);
        
        if isKey(trackTexts, trackID)
            set(trackTexts(trackID), 'Position', [x_pos, y_pos + 0.4, z_pos + boxHeight/2 + 0.2], ...
                'String', labelText);
        else
            hText = text(ax, x_pos, y_pos + 0.4, z_pos + boxHeight/2 + 0.2, labelText, ...
                'Color', objColor, 'FontSize', 9, 'FontWeight', 'bold', ...
                'HorizontalAlignment', 'center', ...
                'BackgroundColor', [0.1 0.1 0.2], ...
                'EdgeColor', objColor, 'LineWidth', 1.5);
            trackTexts(trackID) = hText;
        end
        
        % 방향 화살표
        if speed > 0.1
            arrowScale = 1.0;
            if isKey(trackArrows, trackID)
                delete(trackArrows(trackID)); remove(trackArrows, trackID);
            end
            hArrow = quiver3(ax, x_pos, y_pos, z_pos, ...
                vx*arrowScale, vy*arrowScale, vz*arrowScale, 0, ...
                'Color', objColor, 'LineWidth', 2.0);
            trackArrows(trackID) = hArrow;
        else
            if isKey(trackArrows, trackID)
                delete(trackArrows(trackID)); remove(trackArrows, trackID);
            end
        end
        
        % 궤적 저장/갱신
        if isKey(trackHistory, trackID)
            history = trackHistory(trackID);
        else
            history = struct('x', [], 'y', [], 'z', [], 'time', [], 'color', objColor);
        end
        
        history.x(end+1) = x_pos;
        history.y(end+1) = y_pos;
        history.z(end+1) = z_pos;
        history.time(end+1) = currentTime;
        
        % 최대 길이 제한
        if numel(history.x) > maxTrajectoryLength
            history.x = history.x(end-maxTrajectoryLength+1:end);
            history.y = history.y(end-maxTrajectoryLength+1:end);
            history.z = history.z(end-maxTrajectoryLength+1:end);
            history.time = history.time(end-maxTrajectoryLength+1:end);
        end
        trackHistory(trackID) = history;
        
        % 궤적 선 그리기
        if numel(history.x) > 1
            if isKey(trajectoryLines, trackID)
                set(trajectoryLines(trackID), 'XData', history.x, ...
                    'YData', history.y, 'ZData', history.z);
            else
                hTraj = plot3(ax, history.x, history.y, history.z, '--', ...
                    'Color', objColor, 'LineWidth', 2);
                trajectoryLines(trackID) = hTraj;
            end
        end
    end
    
    % 오래된 궤적 정리 (10초 지난 트랙)
    if ~isempty(trackHistory)
        allHistoryIDs = cell2mat(keys(trackHistory));
        for tid = allHistoryIDs
            if ~ismember(tid, currentTrackIDs)
                if isKey(trackHistory, tid)
                    history = trackHistory(tid);
                    if ~isempty(history.time) && (currentTime - history.time(end) > 10)
                        remove(trackHistory, tid);
                        if isKey(trajectoryLines, tid)
                            delete(trajectoryLines(tid));
                            remove(trajectoryLines, tid);
                        end
                    end
                end
            end
        end
    end
    
    %% ===== 상태 업데이트 =====
    % 타이틀 업데이트 (5프레임마다)
    if mod(module3.frameCount, 5) == 0
        fps = module3.frameCount / toc(loopStartTime);
        title_obj.String = sprintf(['⚡ %.1f FPS | Time: %.1fs | ' ...
            'Raw: %d → Filtered: %d → Clustered: %d → Tracks: %d'], ...
            fps, currentTime, rawCount, filteredCount, postClusterCount, numTracks);
    end
    
    % 콘솔 로그 (100프레임마다)
    if mod(module3.frameCount, 100) == 0
        fps = module3.frameCount / toc(loopStartTime);
        fprintf('⏱️  %.1fs | 📡 %d frames | ⚡ %.1f FPS | 🎯 %d tracks | 🔗 Merged: %d\n', ...
            currentTime, module3.frameCount, fps, numTracks, module2.totalMerged);
    end
    
    drawnow;
end

%% ========== 5. 최종 통계 및 정리 ==========
elapsedTime = toc(loopStartTime);
avgFPS = (module3.frameCount > 0) * (module3.frameCount / elapsedTime);
totalTracks = length(keys(trackHistory));

fprintf('\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n');
fprintf('✅ 시스템 실행 완료\n');
fprintf('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n');
fprintf('📊 최종 통계:\n');
fprintf('   - 총 실행 시간: %.1f초\n', elapsedTime);
fprintf('   - 처리 프레임: %d개\n', module3.frameCount);
fprintf('   - 평균 FPS: %.1f\n', avgFPS);
fprintf('   - 추적된 객체: %d개\n', totalTracks);
fprintf('   - 병합된 Detection: %d개\n', module2.totalMerged);
fprintf('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n\n');

% 타이틀 업데이트
title(ax, sprintf('✅ 완료 | %d개 객체 추적 | 평균 %.1f FPS', totalTracks, avgFPS), ...
    'FontSize', 16, 'Color', 'lime', 'FontWeight', 'bold');

% 모듈 정리
delete(module1);  % 센서 정지 포함
clear module1 module2 module3;

fprintf('🛑 모든 모듈 정리 완료\n');
