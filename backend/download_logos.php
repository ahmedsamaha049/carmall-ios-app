<?php

$brands = [
    'hyundai',
    'kia',
    'toyota',
    'mercedes-benz',
    'bmw',
    'nissan',
    'mitsubishi',
    'chevrolet',
    'ford',
    'jeep',
    'peugeot',
    'renault',
    'honda',
    'mazda',
    'dodge',
    'gmc',
    'lexus',
    'opel',
    'suzuki',
    'audi',
    'fiat',
    'mg',
    'haval',
    'geely',
    'great-wall',
    'ssangyong',
    'ram',
    'skoda',
    'seat',
    'land-rover',
    'range-rover',
    'porsche',
    'chrysler',
    'cadillac',
    'infiniti',
    'subaru',
    'mini',
    'mini-cooper',
    'hummer',
    'lincoln',
    'jaguar',
    'genesis',
    'alfa-romeo',
    'smart',
    'pontiac',
    'ds',
    'tesla',
    'maserati',
    'wuling',
    'bentley',
    'rolls-royce',
    'ferrari',
    'lamborghini',
    'aston-martin',
    'mclaren',
    'lotus',
    'luxeed',
    'bugatti',
    'hennessey',
    'w-motors',
    'buick',
    'byd'
];

$aliases = [
    'mercedes-benz' => ['mercedes-benz', 'mercedes'],
    'mini-cooper' => ['mini-cooper', 'mini'],
    'range-rover' => ['range-rover', 'land-rover'],
    'great-wall' => ['great-wall', 'gwm', 'great_wall'],
    'w-motors' => ['w-motors', 'wmotors', 'w_motors'],
    'alfa-romeo' => ['alfa-romeo', 'alfa_romeo'],
    'aston-martin' => ['aston-martin', 'aston_martin'],
    'rolls-royce' => ['rolls-royce', 'rolls_royce'],
    'land-rover' => ['land-rover', 'land_rover'],
];

$backendDir = __DIR__ . '/public/images/brands';
$flutterDir = dirname(__DIR__) . '/app/assets/images/brands';

if (!is_dir($backendDir)) {
    mkdir($backendDir, 0777, true);
}
if (!is_dir($flutterDir)) {
    mkdir($flutterDir, 0777, true);
}

$context = stream_context_create([
    'http' => [
        'method' => 'GET',
        'header' => "User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64)\r\nAccept: image/png,image/*\r\n",
        'timeout' => 8,
        'ignore_errors' => true,
    ],
    'ssl' => [
        'verify_peer' => false,
        'verify_peer_name' => false,
    ]
]);

$successCount = 0;
$failedList = [];

foreach ($brands as $slug) {
    $slugCandidates = isset($aliases[$slug]) ? $aliases[$slug] : [$slug];
    if (!in_array($slug, $slugCandidates)) {
        array_unshift($slugCandidates, $slug);
    }

    $downloaded = false;

    foreach ($slugCandidates as $cand) {
        $urls = [
            "https://raw.githubusercontent.com/filippofilip95/car-logos-dataset/master/logos/optimized/$cand.png",
            "https://raw.githubusercontent.com/filippofilip95/car-logos-dataset/master/logos/original/$cand.png",
            "https://raw.githubusercontent.com/filippofilip95/car-logos-dataset/master/logos/thumb/$cand.png",
        ];

        foreach ($urls as $url) {
            $content = @file_get_contents($url, false, $context);
            if ($content !== false && strlen($content) > 600 && !str_starts_with($content, '404') && !str_starts_with($content, '<!DOCTYPE')) {
                file_put_contents("$backendDir/$slug.png", $content);
                file_put_contents("$flutterDir/$slug.png", $content);
                echo "✓ Successfully saved $slug (" . strlen($content) . " bytes) from $cand\n";
                $downloaded = true;
                $successCount++;
                break 2;
            }
        }
    }

    if (!$downloaded) {
        echo "✗ Failed downloading $slug\n";
        $failedList[] = $slug;
    }
}

echo "\n=====================================\n";
echo "Total brands: " . count($brands) . "\n";
echo "Successfully downloaded: $successCount\n";
echo "Failed: " . count($failedList) . "\n";
if (!empty($failedList)) {
    echo "Failed list: " . implode(', ', $failedList) . "\n";
}
echo "=====================================\n";
