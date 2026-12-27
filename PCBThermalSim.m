classdef PCBThermalSim < matlab.apps.AppBase

    % Properties that correspond to app components
    properties (Access = public)
        UIFigure                   matlab.ui.Figure

        % Page 1 - Input Page
        InputPanel                 matlab.ui.container.Panel
        InputGridLayout            matlab.ui.container.GridLayout

        PCBWidthLabel              matlab.ui.control.Label
        PCBWidthField              matlab.ui.control.NumericEditField
        PCBHeightLabel             matlab.ui.control.Label
        PCBHeightField             matlab.ui.control.NumericEditField

        ThermalCondLabel           matlab.ui.control.Label
        ThermalCondField           matlab.ui.control.NumericEditField
        DensityLabel               matlab.ui.control.Label
        DensityField               matlab.ui.control.NumericEditField
        SpecificHeatLabel          matlab.ui.control.Label
        SpecificHeatField          matlab.ui.control.NumericEditField

        Source1XField              matlab.ui.control.NumericEditField
        Source1YField              matlab.ui.control.NumericEditField
        Source1PowerField          matlab.ui.control.NumericEditField
        Source2XField              matlab.ui.control.NumericEditField
        Source2YField              matlab.ui.control.NumericEditField
        Source2PowerField          matlab.ui.control.NumericEditField
        Source3XField              matlab.ui.control.NumericEditField
        Source3YField              matlab.ui.control.NumericEditField
        Source3PowerField          matlab.ui.control.NumericEditField

        InitialTempLabel           matlab.ui.control.Label
        InitialTempField           matlab.ui.control.NumericEditField
        AmbientTempLabel           matlab.ui.control.Label
        AmbientTempField           matlab.ui.control.NumericEditField

        TimeStepLabel              matlab.ui.control.Label
        TimeStepField              matlab.ui.control.NumericEditField
        FinalTimeLabel             matlab.ui.control.Label
        FinalTimeField             matlab.ui.control.NumericEditField

        UpdateFreqLabel            matlab.ui.control.Label
        UpdateFreqField            matlab.ui.control.NumericEditField

        StartButton                matlab.ui.control.Button
        ContourModeLabel           matlab.ui.control.Label
        ContourModeDropDown        matlab.ui.control.DropDown

        % Page 2 - Visualization Page
        VisualizationPanel         matlab.ui.container.Panel
        VisualizationGridLayout    matlab.ui.container.GridLayout

        HeatmapAxes                matlab.ui.control.UIAxes
        TempTimeAxes               matlab.ui.control.UIAxes
        ColorbarLabel              matlab.ui.control.Label
        HotspotLabel               matlab.ui.control.Label

        ControlPanel               matlab.ui.container.Panel
        ControlGridLayout          matlab.ui.container.GridLayout
        PauseButton                matlab.ui.control.Button
        ResumeButton               matlab.ui.control.Button
        StopButton                 matlab.ui.control.Button
        BackButton                 matlab.ui.control.Button
        StatusLabel                matlab.ui.control.Label
    end

    properties (Access = private)
        stopFlag  = false
        pauseFlag = false

        T           % Temperature matrix
        x           % X coordinates
        y           % Y coordinates
        t           % Current time
        step_count  % Current step number

        time_history = []
        temp_history = []
        hist_count   = 0

        % Graphics handles (handle-based fast rendering)
        HeatmapHandle
        ContourHandles
        HotspotPlotHandle
        TempLineHandle
        TempDotHandle
        ColorbarHandle

        vizUpdateCount = 0
        CONTOUR_EVERY  = 5

        % Cached title text handles — avoids expensive title() call every frame
        HeatmapTitleHandle
        TempTimeTitleHandle

        % Track last axis limits to skip redundant set operations
        lastTempTimeYLim = [0 1]
        lastTempTimeXLim = [0 1]
    end

    % Component initialization
    methods (Access = private)

        function createComponents(app)

            % Theme colours
            pcbBg    = [0.11  0.32  0.13];   % PCB board green  (page 1 bg)
            pcbPanel = [0.14  0.40  0.16];   % lighter green sub-panels
            pcbTxt   = [0.90  1.00  0.88];   % near-white text on green
            pcbHint  = [0.60  0.85  0.62];   % muted hint text

            dkBg     = [0.14  0.14  0.14];   % dark bg  (page 2)
            dkPanel  = [0.20  0.20  0.20];   % slightly lighter panel
            dkTxt    = [0.92  0.92  0.92];   % light text
            dkDim    = [0.55  0.55  0.55];   % dimmed text
            axTick   = [0.80  0.80  0.80];   % axes tick colour on dark
            axBg     = [0.10  0.10  0.10];   % axes bg on dark

            app.UIFigure = uifigure('Visible', 'on');
            app.UIFigure.Position = [100 100 900 700];
            app.UIFigure.Name = 'PCB Thermal Sim';
            app.UIFigure.Color = pcbBg;

            % Splash screen: shown immediately so EXE feels responsive
            splashLbl = uilabel(app.UIFigure, ...
                'Text',                'Loading PCB Thermal Sim...', ...
                'Position',            [250 315 400 50], ...
                'FontSize',            20, ...
                'FontWeight',          'bold', ...
                'FontColor',           pcbTxt, ...
                'HorizontalAlignment', 'center', ...
                'BackgroundColor',     pcbBg);
            drawnow;   % force the window to paint before building the rest

            % PAGE 1 — INPUT PANEL  (PCB green theme)
            app.InputPanel = uipanel(app.UIFigure);
            app.InputPanel.Title = 'Input Parameters — PCB Thermal Sim';
            app.InputPanel.Position = [20 20 860 660];
            app.InputPanel.FontWeight = 'bold';
            app.InputPanel.FontSize = 14;
            app.InputPanel.BackgroundColor = pcbBg;
            app.InputPanel.ForegroundColor = pcbTxt;

            mainInputGrid = uigridlayout(app.InputPanel, [2 1]);
            mainInputGrid.RowHeight = {'1x', 65};
            mainInputGrid.Padding = [10 10 10 10];
            mainInputGrid.BackgroundColor = pcbBg;

            topArea = uipanel(mainInputGrid);
            topArea.Layout.Row = 1; topArea.Layout.Column = 1;
            topArea.BorderType = 'none';
            topArea.BackgroundColor = pcbBg;

            topGrid = uigridlayout(topArea, [1 3]);
            topGrid.ColumnWidth = {'1x', '1x', '1x'};
            topGrid.Padding = [0 0 0 0];
            topGrid.ColumnSpacing = 12;
            topGrid.BackgroundColor = pcbBg;

            % LEFT: Heat Sources
            leftPanel = uipanel(topGrid);
            leftPanel.Layout.Row = 1; leftPanel.Layout.Column = 1;
            leftPanel.Title = 'Heat Sources';
            leftPanel.FontWeight = 'bold'; leftPanel.FontSize = 11;
            leftPanel.BackgroundColor = pcbPanel;
            leftPanel.ForegroundColor = pcbTxt;

            leftGrid = uigridlayout(leftPanel, [5 4]);
            leftGrid.RowHeight = {30, 'fit', 'fit', 'fit', 'fit'};
            leftGrid.ColumnWidth = {80, '1x', '1x', '1x'};
            leftGrid.Padding = [8 8 8 8];
            leftGrid.RowSpacing = 6; leftGrid.ColumnSpacing = 5;
            leftGrid.BackgroundColor = pcbPanel;

            % Header row
            hdrEmpty = uilabel(leftGrid);
            hdrEmpty.Text = ''; hdrEmpty.Layout.Row = 1; hdrEmpty.Layout.Column = 1;
            hdrX = uilabel(leftGrid); hdrX.Text = 'X Pos (m)';
            hdrX.FontWeight = 'bold'; hdrX.FontColor = pcbTxt;
            hdrX.HorizontalAlignment = 'center';
            hdrX.Layout.Row = 1; hdrX.Layout.Column = 2;
            hdrY = uilabel(leftGrid); hdrY.Text = 'Y Pos (m)';
            hdrY.FontWeight = 'bold'; hdrY.FontColor = pcbTxt;
            hdrY.HorizontalAlignment = 'center';
            hdrY.Layout.Row = 1; hdrY.Layout.Column = 3;
            hdrP = uilabel(leftGrid); hdrP.Text = 'Power (W)';
            hdrP.FontWeight = 'bold'; hdrP.FontColor = pcbTxt;
            hdrP.HorizontalAlignment = 'center';
            hdrP.Layout.Row = 1; hdrP.Layout.Column = 4;

            % Source rows
            srcLabels = {'1st Source','2nd Source','3rd Source'};
            srcXDef   = [0.02, 0.04, 0.06];
            srcYDef   = [0.03, 0.015, 0.045];
            srcPDef   = [4, 7, 5];
            allXF = cell(3,1); allYF = cell(3,1); allPF = cell(3,1);
            for si = 1:3
                lbl = uilabel(leftGrid); lbl.Text = srcLabels{si};
                lbl.FontSize = 10; lbl.FontColor = pcbTxt;
                lbl.Layout.Row = si+1; lbl.Layout.Column = 1;
                allXF{si} = uieditfield(leftGrid, 'numeric');
                allXF{si}.Value = srcXDef(si);
                allXF{si}.Layout.Row = si+1; allXF{si}.Layout.Column = 2;
                allYF{si} = uieditfield(leftGrid, 'numeric');
                allYF{si}.Value = srcYDef(si);
                allYF{si}.Layout.Row = si+1; allYF{si}.Layout.Column = 3;
                allPF{si} = uieditfield(leftGrid, 'numeric');
                allPF{si}.Value = srcPDef(si);
                allPF{si}.Layout.Row = si+1; allPF{si}.Layout.Column = 4;
            end
            app.Source1XField = allXF{1}; app.Source2XField = allXF{2}; app.Source3XField = allXF{3};
            app.Source1YField = allYF{1}; app.Source2YField = allYF{2}; app.Source3YField = allYF{3};
            app.Source1PowerField = allPF{1}; app.Source2PowerField = allPF{2}; app.Source3PowerField = allPF{3};

            hint1 = uilabel(leftGrid);
            hint1.Text = 'Range: X,Y within PCB;  Power 0.1-10 W';
            hint1.FontSize = 8; hint1.FontColor = pcbHint;
            hint1.Layout.Row = 5; hint1.Layout.Column = [1 4];

            % MIDDLE: PCB & Material
            midPanel = uipanel(topGrid);
            midPanel.Layout.Row = 1; midPanel.Layout.Column = 2;
            midPanel.Title = 'PCB & Material';
            midPanel.FontWeight = 'bold'; midPanel.FontSize = 11;
            midPanel.BackgroundColor = pcbPanel; midPanel.ForegroundColor = pcbTxt;

            midGrid = uigridlayout(midPanel, [16 1]);
            midGrid.RowHeight = repmat({20}, 1, 16);
            midGrid.Padding = [8 8 8 8]; midGrid.RowSpacing = 4;
            midGrid.BackgroundColor = pcbPanel;

            midParams = {
                'PCB Width (m):',         0.08,  '  Range: 0.05-0.30 m';
                'PCB Height (m):',        0.06,  '  Range: 0.05-0.30 m';
                'Thermal Cond. (W/mK):', 5,     '  Range: 0.3-200  (FR4: 0.8)';
                'Density (kg/m³):',       2700,  '  Range: 1000-10000';
                'Specific Heat (J/kgK):', 90,   '  Range: 40-2000'
            };
            midFldNames = {'PCBWidthField','PCBHeightField','ThermalCondField','DensityField','SpecificHeatField'};
            midLblNames = {'PCBWidthLabel','PCBHeightLabel','ThermalCondLabel','DensityLabel','SpecificHeatLabel'};
            for mi = 1:5
                r = (mi-1)*3 + 1;
                lbl = uilabel(midGrid); lbl.Text = midParams{mi,1};
                lbl.FontSize = 10; lbl.FontWeight = 'bold'; lbl.FontColor = pcbTxt;
                lbl.Layout.Row = r;
                app.(midLblNames{mi}) = lbl;
                fld = uieditfield(midGrid, 'numeric'); fld.Value = midParams{mi,2};
                fld.Layout.Row = r+1;
                app.(midFldNames{mi}) = fld;
                hl = uilabel(midGrid); hl.Text = midParams{mi,3};
                hl.FontSize = 8; hl.FontColor = pcbHint; hl.Layout.Row = r+2;
            end

            % RIGHT: Simulation Settings
            rgtPanel = uipanel(topGrid);
            rgtPanel.Layout.Row = 1; rgtPanel.Layout.Column = 3;
            rgtPanel.Title = 'Simulation Settings';
            rgtPanel.FontWeight = 'bold'; rgtPanel.FontSize = 11;
            rgtPanel.BackgroundColor = pcbPanel; rgtPanel.ForegroundColor = pcbTxt;

            rgtGrid = uigridlayout(rgtPanel, [16 1]);
            rgtGrid.RowHeight = repmat({20}, 1, 16);
            rgtGrid.Padding = [8 8 8 8]; rgtGrid.RowSpacing = 4;
            rgtGrid.BackgroundColor = pcbPanel;

            simParams = {
                'Initial Temp (°C):',    20,   '  Typical: 20-25°C';
                'Ambient Temp (°C):',    20.5, '  Typical: 20-25°C';
                'Time Step (s):',        0.02, '  Auto-adjusted';
                'Final Time (s):',       30,   '  Range: 10-100 s';
                'Update Every N Steps:', 20,  '  Higher = faster'
            };
            simFldNames = {'InitialTempField','AmbientTempField','TimeStepField','FinalTimeField','UpdateFreqField'};
            simLblNames = {'InitialTempLabel','AmbientTempLabel','TimeStepLabel','FinalTimeLabel','UpdateFreqLabel'};
            for ri = 1:5
                r = (ri-1)*3 + 1;
                lbl = uilabel(rgtGrid); lbl.Text = simParams{ri,1};
                lbl.FontSize = 10; lbl.FontWeight = 'bold'; lbl.FontColor = pcbTxt;
                lbl.Layout.Row = r;
                app.(simLblNames{ri}) = lbl;
                fld = uieditfield(rgtGrid, 'numeric'); fld.Value = simParams{ri,2};
                fld.Layout.Row = r+1;
                app.(simFldNames{ri}) = fld;
                hl = uilabel(rgtGrid); hl.Text = simParams{ri,3};
                hl.FontSize = 8; hl.FontColor = pcbHint; hl.Layout.Row = r+2;
            end
            app.UpdateFreqField.Limits = [1 100];
            app.UpdateFreqField.RoundFractionalValues = 'on';

            % Bottom bar: contour selector + start button
            btnCont = uipanel(mainInputGrid);
            btnCont.Layout.Row = 2; btnCont.Layout.Column = 1;
            btnCont.BorderType  = 'line';
            btnCont.BorderWidth = 2;
            btnCont.HighlightColor = [0.95 0.75 0.10];   % amber border
            btnCont.BackgroundColor = [0.10 0.24 0.11];  % slightly darker green

            % Left accent strip (purely visual — amber bar on the left edge)
            accentBar = uipanel(btnCont);
            accentBar.Position       = [0 0 6 65];
            accentBar.BorderType     = 'none';
            accentBar.BackgroundColor = [0.95 0.75 0.10];

            % ⚙ icon + "Choose Before Starting" notice label
            noticeIcon = uilabel(btnCont);
            noticeIcon.Position  = [14 42 22 20];
            noticeIcon.Text      = '⚙';
            noticeIcon.FontSize  = 15;
            noticeIcon.FontColor = [0.95 0.75 0.10];

            noticeLbl = uilabel(btnCont);
            noticeLbl.Position   = [36 42 260 20];
            noticeLbl.Text       = 'SELECT HEATMAP MODE BEFORE STARTING';
            noticeLbl.FontSize   = 9;
            noticeLbl.FontWeight = 'bold';
            noticeLbl.FontColor  = [0.95 0.75 0.10];

            % Main label
            app.ContourModeLabel = uilabel(btnCont);
            app.ContourModeLabel.Position   = [14 18 185 20];
            app.ContourModeLabel.Text       = 'Contour Lines on Heatmap:';
            app.ContourModeLabel.FontSize   = 10;
            app.ContourModeLabel.FontWeight = 'bold';
            app.ContourModeLabel.FontColor  = pcbTxt;

            % Dropdown — styled amber/dark for visibility
            app.ContourModeDropDown = uidropdown(btnCont);
            app.ContourModeDropDown.Position  = [14 0 286 18];
            app.ContourModeDropDown.Items     = { ...
                'Without Contour Lines', ...
                'Contour Lines without Text  (slightly slower)', ...
                'Contour Lines with Text  (slower)'};
            app.ContourModeDropDown.Value     = 'Without Contour Lines';
            app.ContourModeDropDown.FontSize  = 10;
            app.ContourModeDropDown.BackgroundColor = [0.18 0.12 0.02];
            app.ContourModeDropDown.FontColor = [0.95 0.85 0.40];

            app.StartButton = uibutton(btnCont, 'push');
            app.StartButton.Position = [315 8 240 48];
            app.StartButton.Text = 'Start Simulation  →';
            app.StartButton.FontSize = 15; app.StartButton.FontWeight = 'bold';
            app.StartButton.BackgroundColor = [0.10 0.72 0.15];
            app.StartButton.FontColor = [1 1 1];
            app.StartButton.ButtonPushedFcn = createCallbackFcn(app, @StartButtonPushed, true);

            % PAGE 2 — VISUALIZATION PANEL  (dark theme)
            %
            %  Layout (1 row × 2 columns):
            %    Col 1  (1/4 width, sidebar):
            %      Row 1 — Temp vs Time graph (fills available space, square-ish)
            %      Row 2 — Status label
            %      Row 3 — Hotspot detection info
            %      Row 4 — Buttons (2×2 grid)
            %    Col 2  (3/4 width):
            %      Heatmap + colorbar label
            app.VisualizationPanel = uipanel(app.UIFigure);
            app.VisualizationPanel.Title = 'PCB Thermal Sim — Live View';
            app.VisualizationPanel.Position = [20 20 860 660];
            app.VisualizationPanel.FontWeight = 'bold';
            app.VisualizationPanel.FontSize = 14;
            app.VisualizationPanel.BackgroundColor = dkBg;
            app.VisualizationPanel.ForegroundColor = dkTxt;
            app.VisualizationPanel.Visible = 'off';

            % Top-level 1×2 grid
            app.VisualizationGridLayout = uigridlayout(app.VisualizationPanel, [1 2]);
            app.VisualizationGridLayout.ColumnWidth = {'1x', '3x'};
            app.VisualizationGridLayout.Padding = [6 6 6 6];
            app.VisualizationGridLayout.ColumnSpacing = 6;
            app.VisualizationGridLayout.BackgroundColor = dkBg;

            % LEFT SIDEBAR (1/4 width)
            sideOuter = uipanel(app.VisualizationGridLayout);
            sideOuter.Layout.Row = 1; sideOuter.Layout.Column = 1;
            sideOuter.BorderType = 'none';
            sideOuter.BackgroundColor = dkBg;

            sideGrid = uigridlayout(sideOuter, [4 1]);
            sideGrid.RowHeight = {'1x', 38, 80, 110};
            sideGrid.Padding = [0 0 0 0]; sideGrid.RowSpacing = 6;
            sideGrid.BackgroundColor = dkBg;

            % Row 1: Temp vs Time graph
            graphPanel = uipanel(sideGrid);
            graphPanel.Layout.Row = 1; graphPanel.Layout.Column = 1;
            graphPanel.Title = 'Hotspot Temp. History';
            graphPanel.FontWeight = 'bold'; graphPanel.FontSize = 10;
            graphPanel.BackgroundColor = dkPanel; graphPanel.ForegroundColor = dkTxt;

            graphGrid = uigridlayout(graphPanel, [1 1]);
            graphGrid.Padding = [3 3 3 3]; graphGrid.BackgroundColor = dkPanel;

            app.TempTimeAxes = uiaxes(graphGrid);
            app.TempTimeAxes.Color     = axBg;
            app.TempTimeAxes.XColor    = axTick;
            app.TempTimeAxes.YColor    = axTick;
            app.TempTimeAxes.GridColor = [0.35 0.35 0.35];
            app.TempTimeAxes.GridAlpha = 0.6;
            app.TempTimeAxes.FontSize  = 8;
            xlabel(app.TempTimeAxes, 'Time (s)', 'FontSize', 8, 'Color', axTick);
            ylabel(app.TempTimeAxes, 'Temp (°C)', 'FontSize', 8, 'Color', axTick);
            title(app.TempTimeAxes, '', 'Color', dkTxt, 'FontSize', 9);
            grid(app.TempTimeAxes, 'on');
            app.TempTimeAxes.XLim = [0 1];
            app.TempTimeAxes.YLim = [0 100];

            % Row 2: Status label
            statusPanel = uipanel(sideGrid);
            statusPanel.Layout.Row = 2; statusPanel.Layout.Column = 1;
            statusPanel.BorderType = 'line';
            statusPanel.BackgroundColor = [0.10 0.22 0.10];
            statusPanel.ForegroundColor = [0.50 0.90 0.50];

            statusGrid = uigridlayout(statusPanel, [1 1]);
            statusGrid.Padding = [5 2 5 2]; statusGrid.BackgroundColor = [0.10 0.22 0.10];

            app.StatusLabel = uilabel(statusGrid);
            app.StatusLabel.Layout.Row = 1; app.StatusLabel.Layout.Column = 1;
            app.StatusLabel.Text = 'Status: Ready';
            app.StatusLabel.FontSize = 12; app.StatusLabel.FontWeight = 'bold';
            app.StatusLabel.HorizontalAlignment = 'center';
            app.StatusLabel.FontColor = [0.30 1.00 0.30];

            % Row 3: Hotspot detection info
            hotPanel = uipanel(sideGrid);
            hotPanel.Layout.Row = 3; hotPanel.Layout.Column = 1;
            hotPanel.Title = 'Hotspot Detection';
            hotPanel.FontWeight = 'bold'; hotPanel.FontSize = 10;
            hotPanel.BackgroundColor = [0.18 0.10 0.10];
            hotPanel.ForegroundColor = [1.00 0.55 0.55];

            hotGrid = uigridlayout(hotPanel, [1 1]);
            hotGrid.Padding = [5 4 5 4]; hotGrid.BackgroundColor = [0.18 0.10 0.10];

            app.HotspotLabel = uilabel(hotGrid);
            app.HotspotLabel.Layout.Row = 1; app.HotspotLabel.Layout.Column = 1;
            app.HotspotLabel.Text = sprintf('Temp:  --\nX:  --\nY:  --');
            app.HotspotLabel.FontSize = 10; app.HotspotLabel.FontWeight = 'bold';
            app.HotspotLabel.FontColor = [1.00 0.45 0.45];
            app.HotspotLabel.HorizontalAlignment = 'center';
            app.HotspotLabel.VerticalAlignment = 'center';
            app.HotspotLabel.WordWrap = 'on';

            % Row 4: Control buttons (2×2)
            app.ControlPanel = uipanel(sideGrid);
            app.ControlPanel.Layout.Row = 4; app.ControlPanel.Layout.Column = 1;
            app.ControlPanel.Title = 'Controls';
            app.ControlPanel.FontWeight = 'bold'; app.ControlPanel.FontSize = 10;
            app.ControlPanel.BackgroundColor = dkPanel; app.ControlPanel.ForegroundColor = dkTxt;

            app.ControlGridLayout = uigridlayout(app.ControlPanel, [2 2]);
            app.ControlGridLayout.RowHeight   = {'1x', '1x'};
            app.ControlGridLayout.ColumnWidth = {'1x', '1x'};
            app.ControlGridLayout.Padding     = [6 6 6 6];
            app.ControlGridLayout.RowSpacing  = 5; app.ControlGridLayout.ColumnSpacing = 5;
            app.ControlGridLayout.BackgroundColor = dkPanel;

            app.PauseButton = uibutton(app.ControlGridLayout, 'push');
            app.PauseButton.Layout.Row = 1; app.PauseButton.Layout.Column = 1;
            app.PauseButton.Text = 'Pause';
            app.PauseButton.FontSize = 11; app.PauseButton.FontWeight = 'bold';
            app.PauseButton.BackgroundColor = [0.72 0.55 0.08];
            app.PauseButton.FontColor = [1 1 1]; app.PauseButton.Enable = 'off';
            app.PauseButton.ButtonPushedFcn = createCallbackFcn(app, @PauseButtonPushed, true);

            app.ResumeButton = uibutton(app.ControlGridLayout, 'push');
            app.ResumeButton.Layout.Row = 1; app.ResumeButton.Layout.Column = 2;
            app.ResumeButton.Text = 'Resume';
            app.ResumeButton.FontSize = 11; app.ResumeButton.FontWeight = 'bold';
            app.ResumeButton.BackgroundColor = [0.13 0.58 0.18];
            app.ResumeButton.FontColor = [1 1 1]; app.ResumeButton.Enable = 'off';
            app.ResumeButton.ButtonPushedFcn = createCallbackFcn(app, @ResumeButtonPushed, true);

            app.StopButton = uibutton(app.ControlGridLayout, 'push');
            app.StopButton.Layout.Row = 2; app.StopButton.Layout.Column = 1;
            app.StopButton.Text = 'Stop';
            app.StopButton.FontSize = 11; app.StopButton.FontWeight = 'bold';
            app.StopButton.BackgroundColor = [0.72 0.14 0.14];
            app.StopButton.FontColor = [1 1 1]; app.StopButton.Enable = 'off';
            app.StopButton.ButtonPushedFcn = createCallbackFcn(app, @StopButtonPushed, true);

            app.BackButton = uibutton(app.ControlGridLayout, 'push');
            app.BackButton.Layout.Row = 2; app.BackButton.Layout.Column = 2;
            app.BackButton.Text = '← Back';
            app.BackButton.FontSize = 11; app.BackButton.FontWeight = 'bold';
            app.BackButton.BackgroundColor = [0.33 0.33 0.42];
            app.BackButton.FontColor = [1 1 1];
            app.BackButton.ButtonPushedFcn = createCallbackFcn(app, @BackButtonPushed, true);

            % RIGHT: Heatmap (3/4 width)
            heatPanel = uipanel(app.VisualizationGridLayout);
            heatPanel.Layout.Row = 1; heatPanel.Layout.Column = 2;
            heatPanel.Title = 'Heat Distribution';
            heatPanel.FontWeight = 'bold'; heatPanel.FontSize = 12;
            heatPanel.BackgroundColor = dkPanel; heatPanel.ForegroundColor = dkTxt;

            heatGrid = uigridlayout(heatPanel, [2 1]);
            heatGrid.RowHeight = {'1x', 22};
            heatGrid.Padding = [5 5 5 5]; heatGrid.RowSpacing = 4;
            heatGrid.BackgroundColor = dkPanel;

            app.HeatmapAxes = uiaxes(heatGrid);
            app.HeatmapAxes.Layout.Row = 1; app.HeatmapAxes.Layout.Column = 1;
            app.HeatmapAxes.Color   = axBg;
            app.HeatmapAxes.XColor  = axTick;
            app.HeatmapAxes.YColor  = axTick;
            app.HeatmapAxes.FontSize = 9;
            title(app.HeatmapAxes, 'Temperature Distribution', 'Color', dkTxt);
            xlabel(app.HeatmapAxes, 'X Position (m)', 'Color', axTick);
            ylabel(app.HeatmapAxes, 'Y Position (m)', 'Color', axTick);

            app.ColorbarLabel = uilabel(heatGrid);
            app.ColorbarLabel.Layout.Row = 2; app.ColorbarLabel.Layout.Column = 1;
            app.ColorbarLabel.Text = 'Color Scale:  Blue (Cool)  →  Red (Hot)';
            app.ColorbarLabel.HorizontalAlignment = 'center';
            app.ColorbarLabel.FontSize = 9; app.ColorbarLabel.FontColor = dkDim;

            % UI is fully built — remove splash and show the real layout
            delete(splashLbl);
        end

        % One-time plot initialisation — creates all graphics objects once.
        function initializePlots(app, T_initial, t_final, T_amb)
            ax1 = app.HeatmapAxes;
            ax2 = app.TempTimeAxes;

            dkTxt  = [0.92 0.92 0.92];
            axTick = [0.80 0.80 0.80];

            % Heatmap
            cla(ax1);
            app.HeatmapHandle = imagesc(ax1, app.x, app.y, T_initial);
            set(ax1, 'YDir', 'normal');
            % Pin limits explicitly so the heatmap always fills the full axes
            % area regardless of contour mode — without this, axes can shrink
            % or add padding when no contour object is present.
            ax1.XLim = [app.x(1), app.x(end)];
            ax1.YLim = [app.y(1), app.y(end)];
            ax1.DataAspectRatioMode = 'auto';
            ax1.XLimMode = 'manual';
            ax1.YLimMode = 'manual';
            colormap(ax1, jet);
            app.ColorbarHandle = colorbar(ax1);
            app.ColorbarHandle.Color = axTick;
            caxis(ax1, [min(T_initial(:)), max(T_initial(:)) + 0.01]);

            hold(ax1, 'on');
            contourMode = app.ContourModeDropDown.Value;
            if ~app.isNoContour(contourMode)
                [C, app.ContourHandles] = contour(ax1, app.x, app.y, T_initial, ...
                    10, 'LineColor', 'k', 'LineWidth', 2.5);
                if app.isContourWithText(contourMode)
                    clabel(C, app.ContourHandles, 'FontSize', 10, 'Color', 'k', 'FontWeight', 'bold');
                end
            else
                app.ContourHandles = [];
            end

            % Small red filled circle for hotspot
            app.HotspotPlotHandle = plot(ax1, NaN, NaN, 'o', ...
                'MarkerSize', 7, ...
                'MarkerFaceColor', [1 0 0], ...
                'MarkerEdgeColor', [1 0 0], ...
                'LineWidth', 1.0);
            hold(ax1, 'off');

            title(ax1, 'Temperature at t = 0.00 s', 'Color', dkTxt);
            xlabel(ax1, 'X Position (m)', 'Color', axTick);
            ylabel(ax1, 'Y Position (m)', 'Color', axTick);
            % Cache the title text handle so updateVisualization can update
            % it with a direct set() call instead of the expensive title() fn
            app.HeatmapTitleHandle = get(ax1, 'Title');

            % Temp vs Time
            cla(ax2);
            hold(ax2, 'on');
            app.TempLineHandle = plot(ax2, NaN, NaN, '-', ...
                'Color', [1.00 0.40 0.20], 'LineWidth', 2);
            app.TempDotHandle  = plot(ax2, NaN, NaN, 'o', ...
                'MarkerSize', 5, 'MarkerFaceColor', [1.0 0.2 0.2], ...
                'MarkerEdgeColor', [1.0 0.5 0.5], 'LineWidth', 1);
            hold(ax2, 'off');

            xlabel(ax2, 'Time (s)',   'FontSize', 8, 'Color', axTick);
            ylabel(ax2, 'Temp (°C)', 'FontSize', 8, 'Color', axTick);
            grid(ax2, 'on');
            ax2.XLim = [0 t_final];
            ax2.YLim = [T_amb - 1, T_amb + 10];
            app.lastTempTimeXLim = [0 t_final];
            app.lastTempTimeYLim = [T_amb - 1, T_amb + 10];
            % Cache title handle
            title(ax2, '', 'FontSize', 9, 'Color', [0.92 0.92 0.92]);
            app.TempTimeTitleHandle = get(ax2, 'Title');

            app.vizUpdateCount = 0;
        end
    end

    % Callbacks
    methods (Access = private)

        function StartButtonPushed(app, ~)

            % Read parameters needed for pre-flight checks
            L       = app.PCBWidthField.Value;
            H       = app.PCBHeightField.Value;
            k       = app.ThermalCondField.Value;
            rho     = app.DensityField.Value;
            cp      = app.SpecificHeatField.Value;
            dt      = app.TimeStepField.Value;
            t_final = app.FinalTimeField.Value;

            sourceX     = [app.Source1XField.Value, app.Source2XField.Value, app.Source3XField.Value];
            sourceY     = [app.Source1YField.Value, app.Source2YField.Value, app.Source3YField.Value];
            sourcePower = [app.Source1PowerField.Value, app.Source2PowerField.Value, app.Source3PowerField.Value];

            % CHECK 1: Source positions outside PCB bounds
            badSrc = '';
            srcNames = {'1st','2nd','3rd'};
            for si = 1:3
                if sourceX(si) <= 0 || sourceX(si) >= L
                    badSrc = [badSrc, sprintf('  • %s source X (%.4f m) is outside PCB width (0 – %.3f m)\n', srcNames{si}, sourceX(si), L)]; %#ok<AGROW>
                end
                if sourceY(si) <= 0 || sourceY(si) >= H
                    badSrc = [badSrc, sprintf('  • %s source Y (%.4f m) is outside PCB height (0 – %.3f m)\n', srcNames{si}, sourceY(si), H)]; %#ok<AGROW>
                end
            end
            if ~isempty(badSrc)
                uialert(app.UIFigure, ...
                    sprintf('Heat source position error — please correct before starting:\n\n%s', badSrc), ...
                    'Invalid Source Position', 'Icon', 'error');
                return;
            end

            % CHECK 2: Thermal blow-up risk
            % Estimate steady-state peak temperature rise using a simple
            % lumped model: ΔT ≈ Q_total / (k * perimeter * thickness).
            % We use a conservative proxy: ΔT ≈ Q / (k * L) to flag risk.
            totalPower  = sum(sourcePower);
            approx_dT   = totalPower / (k * max(L, H));   % rough °C estimate
            if approx_dT > 450
                choice = uiconfirm(app.UIFigure, ...
                    sprintf(['WARNING: The combination of high total power (%.1f W) and low\n' ...
                             'thermal conductivity (%.2f W/mK) is likely to push temperatures\n' ...
                             'above 500°C, which will trigger an automatic stop very early.\n\n' ...
                             'Suggested fixes:\n' ...
                             '  • Reduce source power(s)\n' ...
                             '  • Increase thermal conductivity\n\n' ...
                             'Do you want to start anyway?'], totalPower, k), ...
                    'Thermal Blow-Up Risk', ...
                    'Options', {'Start Anyway', 'Go Back'}, ...
                    'DefaultOption', 'Go Back', ...
                    'Icon', 'warning');
                if strcmp(choice, 'Go Back'); return; end
            end

            % CHECK 3: Very slow simulation warning
            % A high alpha forces a tiny dt. Estimate number of required steps.
            nx = 50; ny = 50;
            dx = L / (nx - 1); dy = H / (ny - 1);
            alpha   = k / (rho * cp);
            dt_safe = 0.25 * min(dx^2, dy^2) / alpha * 0.9;
            dt_used = min(dt, dt_safe);
            est_steps = ceil(t_final / dt_used);
            if est_steps > 500000
                est_min = est_steps / 500000;   % very rough minutes proxy
                choice = uiconfirm(app.UIFigure, ...
                    sprintf(['WARNING: These parameters require approximately %s simulation\n' ...
                             'steps (time step forced to %.2e s by stability limit).\n\n' ...
                             'This may run very slowly. Suggested fixes:\n' ...
                             '  • Reduce Final Time\n' ...
                             '  • Reduce Thermal Conductivity (it forces a smaller dt)\n' ...
                             '  • Increase Update Every N Steps (speeds up display)\n\n' ...
                             'Estimated display updates: ~%d\n\n' ...
                             'Do you want to start anyway?'], ...
                             app.formatStepCount(est_steps), dt_used, ...
                             ceil(est_steps / app.UpdateFreqField.Value)), ...
                    'Very Slow Simulation', ...
                    'Options', {'Start Anyway', 'Go Back'}, ...
                    'DefaultOption', 'Go Back', ...
                    'Icon', 'warning');
                if strcmp(choice, 'Go Back'); return; end
            end

            % All checks passed — launch
            app.InputPanel.Visible = 'off';
            app.VisualizationPanel.Visible = 'on';
            app.PauseButton.Enable  = 'on';
            app.StopButton.Enable   = 'on';
            app.ResumeButton.Enable = 'off';
            app.stopFlag  = false;
            app.pauseFlag = false;
            app.time_history = []; app.temp_history = []; app.hist_count = 0;
            runSimulation(app);
        end

        % Helper: format a large step count as a readable string
        function str = formatStepCount(~, n)
            if n >= 1e6
                str = sprintf('%.1f million', n/1e6);
            else
                str = sprintf('%s', num2str(n, '%d'));
            end
        end

        function PauseButtonPushed(app, ~)
            app.pauseFlag = true;
            app.PauseButton.Enable  = 'off';
            app.ResumeButton.Enable = 'on';
            app.StatusLabel.Text = 'Status: Paused';
            app.StatusLabel.FontColor = [1.00 0.80 0.20];
        end

        function ResumeButtonPushed(app, ~)
            app.pauseFlag = false;
            app.PauseButton.Enable  = 'on';
            app.ResumeButton.Enable = 'off';
            app.StatusLabel.Text = 'Status: Running...';
            app.StatusLabel.FontColor = [0.30 1.00 0.30];
        end

        function StopButtonPushed(app, ~)
            app.stopFlag  = true;
            app.pauseFlag = false;
            app.StatusLabel.Text = 'Status: Stopped';
            app.StatusLabel.FontColor = [1.00 0.40 0.40];
        end

        function BackButtonPushed(app, ~)
            app.stopFlag  = true;
            app.pauseFlag = false;
            app.VisualizationPanel.Visible = 'off';
            app.InputPanel.Visible = 'on';
        end

        % Main simulation
        function runSimulation(app)
            app.StatusLabel.Text = 'Status: Running...';
            app.StatusLabel.FontColor = [0.30 1.00 0.30];

            L               = app.PCBWidthField.Value;
            H               = app.PCBHeightField.Value;
            k               = app.ThermalCondField.Value;
            rho             = app.DensityField.Value;
            cp              = app.SpecificHeatField.Value;
            T_initial       = app.InitialTempField.Value;
            T_amb           = app.AmbientTempField.Value;
            dt              = app.TimeStepField.Value;
            t_final         = app.FinalTimeField.Value;
            update_interval = app.UpdateFreqField.Value;

            sourceX     = [app.Source1XField.Value, app.Source2XField.Value, app.Source3XField.Value];
            sourceY     = [app.Source1YField.Value, app.Source2YField.Value, app.Source3YField.Value];
            sourcePower = [app.Source1PowerField.Value, app.Source2PowerField.Value, app.Source3PowerField.Value];

            nx = 50; ny = 50;
            dx = L / (nx - 1); dy = H / (ny - 1);

            component_size = 0.002;
            comp_cells_x   = max(1, round(component_size / dx));
            comp_cells_y   = max(1, round(component_size / dy));
            alpha = k / (rho * cp);

            dt_max = 0.25 * min(dx^2, dy^2) / alpha;
            if dt > dt_max
                dt = dt_max * 0.9;
                % No pause — just update the label and continue immediately
                app.StatusLabel.Text = sprintf('Status: dt auto-clamped → %.2e s', dt);
                drawnow limitrate;
            end

            app.x = linspace(0, L, nx);
            app.y = linspace(0, H, ny);

            % Pre-extract source regions as plain arrays (faster than structs)
            num_sources  = length(sourceX);
            src_iy_start = zeros(1, num_sources, 'int32');
            src_iy_end   = zeros(1, num_sources, 'int32');
            src_ix_start = zeros(1, num_sources, 'int32');
            src_ix_end   = zeros(1, num_sources, 'int32');
            heat_per_cell = zeros(1, num_sources);
            for i = 1:num_sources
                [~, ix] = min(abs(app.x - sourceX(i)));
                [~, iy] = min(abs(app.y - sourceY(i)));
                ix_s = max(1,  ix - floor(comp_cells_x/2));
                ix_e = min(nx, ix + floor(comp_cells_x/2));
                iy_s = max(1,  iy - floor(comp_cells_y/2));
                iy_e = min(ny, iy + floor(comp_cells_y/2));
                src_ix_start(i) = ix_s;  src_ix_end(i) = ix_e;
                src_iy_start(i) = iy_s;  src_iy_end(i) = iy_e;
                area = (ix_e-ix_s+1) * (iy_e-iy_s+1) * dx * dy;
                heat_per_cell(i) = sourcePower(i) * dt / (rho * cp * area);
            end

            coeff_x = alpha * dt / dx^2;
            coeff_y = alpha * dt / dy^2;

            max_steps     = ceil(t_final / dt);
            max_viz_steps = ceil(max_steps / update_interval) + 2;
            app.time_history = zeros(1, max_viz_steps);
            app.temp_history = zeros(1, max_viz_steps);
            app.hist_count   = 0;

            % Use LOCAL variables for T — property access in a tight loop
            % is significantly slower than a stack-allocated local. We only
            % write back to app.T once per visualization batch.
            T     = ones(ny, nx) * T_initial;   % working temperature matrix
            T_new = zeros(ny, nx);               % pre-allocated; never reallocated

            app.T = T;
            initializePlots(app, T, t_final, T_amb);

            t          = 0;
            step_count = 0;
            errorMsg   = '';

            % Safety check every N steps (not every step)
            SAFETY_EVERY = 50;

            while t < t_final && ~app.stopFlag
                while app.pauseFlag && ~app.stopFlag
                    pause(0.05); drawnow;
                end
                if app.stopFlag; break; end

                % Inner batch: run update_interval steps without touching UI
                steps_this_batch = min(update_interval, max_steps - step_count);
                for inner = 1:steps_this_batch

                    % Apply heat sources
                    for i = 1:num_sources
                        T(src_iy_start(i):src_iy_end(i), src_ix_start(i):src_ix_end(i)) = ...
                            T(src_iy_start(i):src_iy_end(i), src_ix_start(i):src_ix_end(i)) + heat_per_cell(i);
                    end

                    % Finite-difference diffusion step (vectorized, no allocation)
                    T_new(2:end-1, 2:end-1) = T(2:end-1, 2:end-1) + ...
                        coeff_y * (T(3:end,   2:end-1) - 2*T(2:end-1,2:end-1) + T(1:end-2, 2:end-1)) + ...
                        coeff_x * (T(2:end-1, 3:end)   - 2*T(2:end-1,2:end-1) + T(2:end-1, 1:end-2));

                    % Boundary conditions
                    T_new(1,:)   = T_amb;  T_new(end,:) = T_amb;
                    T_new(:,1)   = T_amb;  T_new(:,end) = T_amb;

                    % Swap buffers (no reallocation)
                    tmp = T;  T = T_new;  T_new = tmp;

                    t          = t + dt;
                    step_count = step_count + 1;

                    % Safety check — only every SAFETY_EVERY steps
                    if mod(step_count, SAFETY_EVERY) == 0
                        T_flat = T(:);
                        if any(isnan(T_flat)) || any(isinf(T_flat))
                            errorMsg = 'ERROR: NaN/Inf detected!'; break;
                        end
                        if max(T_flat) > 500
                            errorMsg = 'ERROR: >500°C!'; break;
                        end
                    end
                end

                % Write local T back to app once per batch (not every step)
                app.T          = T;
                app.t          = t;
                app.step_count = step_count;

                if ~isempty(errorMsg)
                    app.StatusLabel.Text = errorMsg;
                    app.StatusLabel.FontColor = [1 0.3 0.3];
                    break;
                end

                updateVisualization(app, T_amb);
            end

            app.PauseButton.Enable  = 'off';
            app.ResumeButton.Enable = 'off';
            app.StopButton.Enable   = 'off';
            if ~app.stopFlag && isempty(errorMsg)
                app.StatusLabel.Text = 'Status: Completed';
                app.StatusLabel.FontColor = [0.30 1.00 0.30];
            end
        end

        % Fast handle-based visualisation update — no cla, no recreation
        function updateVisualization(app, T_amb)   %#ok<INUSD>
            app.vizUpdateCount = app.vizUpdateCount + 1;

            % Single pass over T for all scalar stats
            T_flat  = app.T(:);
            maxTemp = max(T_flat);
            minTemp = min(T_flat);
            [~, idx] = max(T_flat);
            [hotY, hotX] = ind2sub(size(app.T), idx);
            hotspotX = app.x(hotX);
            hotspotY = app.y(hotY);

            app.hist_count = app.hist_count + 1;
            n = app.hist_count;
            if n > length(app.time_history)
                app.time_history(end+1) = 0;
                app.temp_history(end+1) = 0;
            end
            app.time_history(n) = app.t;
            app.temp_history(n) = maxTemp;
            tHist    = app.time_history(1:n);
            TempHist = app.temp_history(1:n);

            % Heatmap: only update pixel data and color range
            set(app.HeatmapHandle, 'CData', app.T);
            if maxTemp - minTemp < 1e-6; maxTemp = minTemp + 1e-6; end
            caxis(app.HeatmapAxes, [minTemp, maxTemp]);

            % Hotspot marker
            set(app.HotspotPlotHandle, 'XData', hotspotX, 'YData', hotspotY);

            % Contour lines
            contourMode = app.ContourModeDropDown.Value;
            if app.isNoContour(contourMode)
                if ~isempty(app.ContourHandles) && all(isvalid(app.ContourHandles))
                    delete(app.ContourHandles);
                    app.ContourHandles = [];
                end
            else
                if mod(app.vizUpdateCount, app.CONTOUR_EVERY) == 1
                    if ~isempty(app.ContourHandles) && all(isvalid(app.ContourHandles))
                        delete(app.ContourHandles);
                    end
                    hold(app.HeatmapAxes, 'on');
                    if (maxTemp - minTemp) > 1e-6
                        [C, app.ContourHandles] = contour(app.HeatmapAxes, ...
                            app.x, app.y, app.T, 10, 'LineColor', 'k', 'LineWidth', 2.5);
                        if app.isContourWithText(contourMode)
                            clabel(C, app.ContourHandles, 'FontSize', 10, ...
                                'Color', 'k', 'FontWeight', 'bold');
                        end
                    else
                        [~, app.ContourHandles] = contour(app.HeatmapAxes, ...
                            app.x, app.y, app.T, 1, 'LineColor', 'none');
                    end
                    hold(app.HeatmapAxes, 'off');
                    uistack(app.HotspotPlotHandle, 'top');
                    % Re-pin limits only after a contour redraw
                    app.HeatmapAxes.XLim = [app.x(1), app.x(end)];
                    app.HeatmapAxes.YLim = [app.y(1), app.y(end)];
                end
            end

            % Titles via cached handles — avoids expensive title() call
            set(app.HeatmapTitleHandle,  'String', ...
                sprintf('Temperature at t = %.2f s', app.t));
            set(app.TempTimeTitleHandle, 'String', ...
                sprintf('%.4f°C', maxTemp));

            % Labels — only update text (no layout triggered)
            app.ColorbarLabel.Text = sprintf( ...
                'Color Scale:  %.2f°C (Blue)  →  %.2f°C (Red)', minTemp, maxTemp);
            app.HotspotLabel.Text = sprintf( ...
                'Temp:  %.4f °C\nX:  %.5f m\nY:  %.5f m', maxTemp, hotspotX, hotspotY);

            % Temp vs Time line
            set(app.TempLineHandle, 'XData', tHist,    'YData', TempHist);
            set(app.TempDotHandle,  'XData', tHist(n), 'YData', TempHist(n));

            % Only update axis limits when they've shifted meaningfully
            minT   = min(TempHist);
            rng    = maxTemp - minT;
            pad    = max(rng * 0.1, 0.005);
            newYLim = [minT - pad, maxTemp + pad];
            newXLim = [0, max(tHist(n) * 1.05, 1)];
            if abs(newYLim(1) - app.lastTempTimeYLim(1)) > pad*0.5 || ...
               abs(newYLim(2) - app.lastTempTimeYLim(2)) > pad*0.5
                app.TempTimeAxes.YLim = newYLim;
                app.lastTempTimeYLim  = newYLim;
            end
            if abs(newXLim(2) - app.lastTempTimeXLim(2)) > 0.5
                app.TempTimeAxes.XLim = newXLim;
                app.lastTempTimeXLim  = newXLim;
            end

            drawnow limitrate;
        end
    end

    % App construction / destruction
    methods (Access = public)

        function app = PCBThermalSim
            createComponents(app);
            registerApp(app, app.UIFigure);
            if nargout == 0
                clear app;
            end
        end

        function delete(app)
            delete(app.UIFigure);
        end
    end

    % Contour mode helpers — insulate all logic from the exact label strings
    methods (Access = private)
        function tf = isNoContour(~, mode)
            % True when the user selected "Without Contour Lines"
            tf = contains(mode, 'Without');
        end
        function tf = isContourWithText(~, mode)
            % True when the user selected the "with Text" option
            tf = contains(mode, 'with Text');
        end
    end
end